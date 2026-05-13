
import sys
from pathlib import Path
import subprocess
from collections import defaultdict
from Bio import SeqIO
from Bio.SeqRecord import SeqRecord
import re
import os
import polars as pl

# read fasta
def write_temp_fasta(input_fa, temp_fa):

    mapping = {}

    records = []

    for i, record in enumerate(SeqIO.parse(input_fa, "fasta"), start=1):

        temp_id = f"seq{i}"

        mapping[temp_id] = record.id

        records.append(
            SeqRecord(
                record.seq,
                id=temp_id,
                description=""
            )
        )

    SeqIO.write(records, temp_fa, "fasta")

    return mapping
# find ORFs both strands EMBOSS getorf
# getorf -sequence input.fa -outseq orfs.fa -minsize 100
# get top 3 ORFs
def get_top_3_orfs(input_fa, output_fa, mapping):
    cmd = [
        "getorf",
        "-sequence", str(input_fa),
        "-outseq", str(output_fa),
        "-minsize", "300"
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        print(result.stderr)
        raise RuntimeError("getorf failed")
    
    # here put all ORFs grouped to parent seq
    orf_dict = defaultdict(list)
    
    for record in SeqIO.parse(output_fa, "fasta"):
        desc = record.description
        # parse nt coordinates from emboss
        m = re.search(r"\[(\d+)\s*-\s*(\d+)\]", desc)

        if not m:
            continue

        start = int(m.group(1))
        end = int(m.group(2))
        # abs means it does not matter if coords are reversed, it gives the difference
        length = abs(end - start) + 1

        strand = "+"
        if start > end:
            strand = "-"

        temp_parent = record.id.rsplit("_", 1)[0]
        parent = mapping[temp_parent]
        orf_dict[parent].append(length)

    # get the top3 longest orfs
   # build rows for polars
    rows = []

    for parent, lengths in orf_dict.items():

        lengths = sorted(lengths, reverse=True)

        rows.append({
            "name": parent,
            "orf1": lengths[0] if len(lengths) > 0 else 0,
            "orf2": lengths[1] if len(lengths) > 1 else 0,
            "orf3": lengths[2] if len(lengths) > 2 else 0,
        })

    return pl.DataFrame(rows)


def blast_self(input_fa, threads=8):

    # build DB
    subprocess.run(["makeblastdb", "-in", input_fa, "-dbtype", "nucl"], check=True)

    # run BLAST
    cmd = [
        "blastn",
        "-query", input_fa,
        "-db", input_fa,
        "-outfmt", "6",
        "-num_threads", str(threads),
        "-evalue", "500",
        "-word_size", "11",
        "-gapopen", "4",
        "-gapextend", "1",
        "-reward", "1",
        "-penalty", "-1"
    ]

    result = subprocess.run(cmd, capture_output=True, text=True, check=True)

    cols = ["qseqid","sseqid","pident","length","mismatch","gapopen","qstart","qend","sstart","send", "evalue","bitscore"]

    if not result.stdout.strip():
        return pl.DataFrame(schema=cols)

    rows = [line.split("\t") for line in result.stdout.strip().split("\n")]
    df = pl.DataFrame(rows, schema=cols, orient="row")
    df = df.with_columns([
        pl.col("qstart").cast(pl.Int64),
        pl.col("qend").cast(pl.Int64),
        pl.col("sstart").cast(pl.Int64),
        pl.col("send").cast(pl.Int64),
    ])
    # self hits only
    df = df.filter((pl.col("qseqid") == pl.col("sseqid")))
    # remove diagonal self hits
    df = df.filter(
        ~(
            (pl.col("qstart") == pl.col("sstart")) &
            (pl.col("qend") == pl.col("send"))
        )
    )

    return df


def classify_ltr_tir_maxtr(df, te_len):
    # diagonal self hits already removed
    # if negative then reverse, postive forward
    df = df.with_columns([
        (pl.col("qend") - pl.col("qstart")).alias("qdir"),
        (pl.col("send") - pl.col("sstart")).alias("sdir"),
    ])
    # if negative they are not same orientation, if positive they are
    df = df.with_columns([
        (pl.col("qdir") * pl.col("sdir")).alias("orientation_score")
    ])
    # just the alignment legnth
    df = df.with_columns([(pl.col("qend") - pl.col("qstart")).abs().alias("aln_len")])

    # find the biggest TR that is not LTR or TIR
    # must not be within 10 % of ends
    df = df.with_columns([
        (pl.col("qstart") > 0.1 * te_len).alias("not_left"),
        (pl.col("qend") < 0.9 * te_len).alias("not_right"),
    ])

    maxTR = (
        df.filter(pl.col("not_left") & pl.col("not_right"))
          .select(pl.col("aln_len").max())
          .item()
    )
    # ---- get the TIR or LTR
    # must be same orientation to be LTR or TIR
    df = df.with_columns([
        pl.when(pl.col("orientation_score") > 0)
            .then(pl.lit("LTR"))
            .otherwise(pl.lit("TIR"))
            .alias("type")
    ])

    # terminal filter to ones cloest to ends within 10 %
    df = df.with_columns([
        pl.col("qstart").min().over("qseqid").alias("qmin"),
        pl.col("qend").max().over("qseqid").alias("qmax"),
    ])

    df = df.filter(
        (pl.col("qmin") < 0.1 * te_len) &
        (pl.col("qmax") > 0.9 * te_len)
    )

    return df, maxTR

def polyA_length(seq, min_len=10):
    seq = seq.upper()
    left_A = len(seq) - len(seq.lstrip("A"))
    left_T = len(seq) - len(seq.lstrip("T"))
    right_A = len(seq) - len(seq.rstrip("A"))
    right_T = len(seq) - len(seq.rstrip("T"))
    return max(left_A, left_T, right_A, right_T)

def get_TE_structs(df, seq, te_len, minLTR=10, minTIR=10, minpolyA=10):

    polyA_len = polyA_length(seq)
    blast_hits = len(df)

    if blast_hits == 0:
        return 0, 0, polyA_len, 0

    df, maxTR = classify_ltr_tir_maxtr(df, te_len)

    ltr_len = df.filter(pl.col("type") == "LTR")["aln_len"].max()
    tir_len = df.filter(pl.col("type") == "TIR")["aln_len"].max()

    return (
        ltr_len or 0,
        tir_len or 0,
        polyA_len,
        maxTR
    )

def load_fasta(fa):
    return {r.id: str(r.seq) for r in SeqIO.parse(fa, "fasta")}

# ------------ main -----------------
if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(f"usage: {sys.argv[0]} library.fa")
        sys.exit(1)
    lib = Path(sys.argv[1])
    threads = os.cpu_count()
    temp_input = lib.with_suffix(".tmp")
    orf_fa = lib.with_suffix(".orfs.fa")
    seqs = load_fasta(lib)

    mapping = write_temp_fasta(lib, temp_input)
    top3 = get_top_3_orfs(temp_input, orf_fa, mapping)
    print(top3)
    blast_out = blast_self(lib, threads)
    print(blast_out)

    # TE lengths per element
    te_lengths = pl.DataFrame({
        "qseqid": list(seqs.keys()),
        "te_len": [len(v) for v in seqs.values()]
    })
    print(te_lengths)

    # the loop to get the TE structs
    results = []

    for row in te_lengths.iter_rows(named=True):

        qseqid = row["qseqid"]
        te_len = row["te_len"]

        seq = seqs[qseqid]
        sub_df = blast_out.filter(pl.col("qseqid") == qseqid)

        if sub_df.height == 0:
            ltr = 0
            tir = 0
            maxTR = 0
            polyA = polyA_length(seq)
            hits = 0
        else:
            ltr, tir, polyA, maxTR = get_TE_structs(sub_df, seq, te_len)
            hits = sub_df.height

        results.append({
            "name": qseqid,
            "length": te_len,
            "LTR": ltr,
            "TIR": tir,
            "polyA": polyA,
            "maxTR": maxTR,
            "blast_hits": hits
        })
    te_structs = pl.DataFrame(results)
    print(te_structs)

    final_stats = te_structs.join(top3, on="name", how="left")
    print(final_stats)
