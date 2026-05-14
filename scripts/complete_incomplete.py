#!/usr/bin/env python3

import sys
import argparse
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
    subprocess.run(
    ["makeblastdb", "-in", input_fa, "-dbtype", "nucl"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=True
    )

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
        (pl.col("qstart") > 0.2 * te_len).alias("not_left"),
        (pl.col("qend") < 0.8 * te_len).alias("not_right"),
    ])

    maxTR = (
        df.filter(pl.col("not_left") & pl.col("not_right"))
          .select(pl.col("aln_len").max())
          .item()
    )
    # ---- get the TIR or LTR
    # must be same orientation to be LTR or TIR
    # mean orientation alignment score
    # times self to make positive, then divide by alignment length
    ltr_score = (
        df.select(
            (pl.col("orientation_score").cast(pl.Float64) * pl.col("aln_len"))
            .sum()
            / pl.col("aln_len").sum()
        )
        .item()
    )
    if ltr_score >= 0.5:
        termini_type = "LTR"
    elif ltr_score < 0.5:
        termini_type = "TIR"
    
    df = df.with_columns(pl.lit(termini_type).alias("type"))
  
    # terminal filter to ones cloest to ends within 20 %
    df = df.with_columns([
        pl.col("qstart").min().over("qseqid").alias("qmin"),
        pl.col("qend").max().over("qseqid").alias("qmax"),
    ])

    df = df.filter(
        (pl.col("qmin") < 0.2 * te_len) &
        (pl.col("qmax") > 0.8 * te_len)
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

def split_comp_incomp(lib_stats_tsv):
    """
    Criteria to assign complete/imcomplete, incomplete if:
    1. if any TE has maxTR over half its length
    2. is TIR/MITE and has no TIRs
    3. is LTR and LTRs less than 20 % of TE length OR
        has no ORF over 1500 bp
    4. is SINE and is not between 150-500 bp long OR
        has a tandem repeat longer than 50 bp
    5. is LINE and is not between 2500-15000 bp long OR
        has no ORF over 1200 bp
    6. is Helitron and is < 3000 bp long OR
        has no ORF over 1500 bp
    7. is DIRS and is not between 2500-15000 bp long OR
        has no ORF over 1200 bp OR
        has tandem repeat longer than LTRs and/or TIRs
    8. is Maverick and is < 8000 bp long OR
        has no ORF over 1200 bp
    The following are always Complete:
    9. Cryptons
    10. PLEs
    11. Any other TE classification (e.g. Unclassified, etc)


    """
    lb = pl.read_csv(lib_stats_tsv, separator="\t")
    lb = lb.with_columns(pl.lit(True).alias("complete"))
    lb = lb.with_columns(pl.lit("unknown").alias("type"))

    # assign common name in case is repeatmasker or orozco format
    lb = lb.with_columns(
        pl.when((pl.col("name").str.contains(r"#DNA|#TIR|CLASSII/TIR|CLASSII/MITE")))
        .then(pl.lit("DNA")).otherwise(pl.col("type")).alias("type")
    )
    lb = lb.with_columns(
        pl.when((pl.col("name").str.contains(r"#LTR|CLASSI/LTR")))
        .then(pl.lit("LTR")).otherwise(pl.col("type")).alias("type")
    )

    lb = lb.with_columns(
        pl.when((pl.col("name").str.contains(r"#SINE|CLASSI/SINE")))
        .then(pl.lit("SINE")).otherwise(pl.col("type")).alias("type")
    )

    lb = lb.with_columns(
        pl.when((pl.col("name").str.contains(r"#LINE|CLASSI/LINE")))
        .then(pl.lit("LINE")).otherwise(pl.col("type")).alias("type")
    )

    lb = lb.with_columns(
        pl.when((pl.col("name").str.contains(r"#RC|CLASSII/HELITRON|HELENTRON")))
        .then(pl.lit("RC")).otherwise(pl.col("type")).alias("type")
    )

    lb = lb.with_columns(
        pl.when((pl.col("name").str.contains(r"#DIRS|LTR/DIRS|LTR/Ngaro|LTR/Viper|CLASSI/DIRS")))
        .then(pl.lit("DIRS")).otherwise(pl.col("type")).alias("type")
    )

    lb = lb.with_columns(
        pl.when((pl.col("name").str.contains(r"#DNA/Maverick|CLASSII/MAVERICK")))
        .then(pl.lit("Maverick")).otherwise(pl.col("type")).alias("type")
    )

    lb = lb.with_columns(
        pl.when((pl.col("name").str.contains(r"#DNA/Crypton|CLASSII/CRYPTON")))
        .then(pl.lit("Crypton")).otherwise(pl.col("type")).alias("type")
    )

    lb = lb.with_columns(
        pl.when((pl.col("name").str.contains(r"#PLE|CLASSI/PLE|Penelope")))
        .then(pl.lit("PLE")).otherwise(pl.col("type")).alias("type")
    )


    # ----- apply criteria
    # starting with all set to complete True
    # therefore, TEs not assessed by these criteria will pass as complete by default
    # 1. maxTR criteria for all TEs
    lb = lb.with_columns(
        pl.when(pl.col("maxTR") >= (pl.col("length") * 0.5))
        .then(False).otherwise(pl.col("complete")).alias("complete")
    )

    # DNA (TIRs/MITEs)
    lb = lb.with_columns(
        pl.when((pl.col("type") == "DNA") & (pl.col("TIR") == 0))
        .then(False).otherwise(pl.col("complete")).alias("complete")
    )
    # LTRs
    lb = lb.with_columns(
        pl.when(
            (pl.col("type") == "LTR") &
            (
                (pl.col("LTR") < (pl.col("length") * 0.2)) |
                (
                    (pl.col("orf1") < 1500) &
                    (pl.col("orf2") < 1500) &
                    (pl.col("orf3") < 1500)
                )
            )
        )
        .then(False).otherwise(pl.col("complete")).alias("complete")
    )
    # SINE
    lb = lb.with_columns(
        pl.when(
            (pl.col("type") == "SINE") &
            (
                (pl.col("length") < 150) |
                (pl.col("length") > 500) |
                (pl.col("maxTR") > 50)
            )
        )
        .then(False).otherwise(pl.col("complete")).alias("complete")
    )
    # LINE
    lb = lb.with_columns(
        pl.when(
            (pl.col("type") == "LINE") &
            (
                (
                    (pl.col("length") < 2500) |
                    (pl.col("length") > 15000) |
                    (
                        (pl.col("orf1") < 1200) &
                        (pl.col("orf2") < 1200) &
                        (pl.col("orf3") < 1200)
                    )
                )
            )
        )
        .then(False).otherwise(pl.col("complete")).alias("complete")
    )
    # RCs Helitrons
    lb = lb.with_columns(
        pl.when(
            (pl.col("type") == "RC") &
            (
                (
                    (pl.col("length") < 3000) |
                    (
                        (pl.col("orf1") < 1500) &
                        (pl.col("orf2") < 1500) &
                        (pl.col("orf3") < 1500)
                    )
                )
            )
        )
        .then(False).otherwise(pl.col("complete")).alias("complete")
    )

    # DIRS
    lb = lb.with_columns(
        pl.when(
            (pl.col("type") == "DIRS") &
            (
                (
                    (pl.col("length") < 2500) |
                    (pl.col("length") > 15000) |
                    (
                        (pl.col("orf1") < 1200) &
                        (pl.col("orf2") < 1200) &
                        (pl.col("orf3") < 1200)
                    ) |
                    (
                        (pl.col("LTR") <= pl.col("maxTR")) &
                        (pl.col("TIR") <= pl.col("maxTR"))
                    )
                )
            )
        )
        .then(False).otherwise(pl.col("complete")).alias("complete")
    )

    # Maverick
    lb = lb.with_columns(
        pl.when(
            (pl.col("type") == "Maverick") &
            (
                (
                    (pl.col("length") < 8000) |
                    (
                        (pl.col("orf1") < 1200) &
                        (pl.col("orf2") < 1200) &
                        (pl.col("orf3") < 1200)
                    )
                )
            )
        )
        .then(False).otherwise(pl.col("complete")).alias("complete")
    )
    # Cryptons pass automatically
    lb = lb.with_columns(pl.when(pl.col("type") == "Crypton").then(True).otherwise(pl.col("complete")).alias("complete"))

    # Penelopes pass automatically
    lb = lb.with_columns(pl.when(pl.col("type") == "PLE").then(True).otherwise(pl.col("complete")).alias("complete"))
    lb = lb.sort(["type", "complete"])
    return lb

def write_fasta(records, path):
    with open(path, "w") as f:
        for name, seq in records:
            f.write(f">{name}\n{seq}\n")

# ------------ main -----------------
if __name__ == "__main__":
    parser = argparse.ArgumentParser(
                    prog="CompleteIncomplete",
                    description=("Generates completeness stats for a TE library, "
                        "and outputs a .tsv of these stats, "
                        "and a TE library split into complete and incomplete models."),
                    epilog=(
                        "USAGE: complete_incomplete.py -i <TE library fasta> -o <output directory> -t <number of threads>\n\n"
                            "REQUIRES: blast, EMBOSS getorf, python polars\n\n"
                            "OUTPUTS:\n"
                            "lib stats .tsv: <OUTDIR>/<INPUT basename>.stats.tsv\n"
                            "complete incomplete library fastas: <OUTDIR>/<INPUT basename>.complete.fa, <OUTDIR>/<INPUT basename>.incomplete.fa\n"

                        ),
                        formatter_class=argparse.RawDescriptionHelpFormatter
                    )
    parser.add_argument("-i", "--input", required=True, help="TE library fasta. Fasta headers formatted as <family>#<classification>. Accepts Repeatmasker or MCHelper formatted classification")
    parser.add_argument("-o", "--outdir", default=".", help="Path to output directory")
    parser.add_argument("-t", "--threads", default=os.cpu_count(), help="Number of threads")

    args = parser.parse_args()

    lib = Path(args.input)
    outdir = Path(args.outdir)
    threads = args.threads


    outdir.mkdir(exist_ok=True)
    base = outdir / lib.name
    # file outputs
    temp_input = base.with_suffix(".tmp")
    orf_fa = base.with_suffix(".orfs.fa")
    stats_tmp_out = base.with_suffix(".stats.tmp")
    final_stats_out = base.with_suffix(".stats.tsv")
    complete_fa_out = base.with_suffix(".complete.fa")
    incomplete_fa_out = base.with_suffix(".incomplete.fa")

    print("Generating stats for lib...")
    seqs = load_fasta(lib)

    mapping = write_temp_fasta(lib, temp_input)
    top3 = get_top_3_orfs(temp_input, orf_fa, mapping)
    blast_out = blast_self(lib, threads)

    # TE lengths per element
    te_lengths = pl.DataFrame({
        "qseqid": list(seqs.keys()),
        "te_len": [len(v) for v in seqs.values()]
    })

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

    stats_tmp = te_structs.join(top3, on="name", how="left").fill_null(0)

    stats_tmp.write_csv(stats_tmp_out, separator="\t")

    print("Assigning complete and incomplete to sequences...")

    final_stats = split_comp_incomp(stats_tmp_out)
    final_stats.write_csv(final_stats_out, separator="\t")
    count = final_stats.group_by("complete").agg(pl.len().alias("count"))
    print(count)
    print(f"Written lib stats to: {final_stats_out}")
    # split df and write to fastas
    complete_df = final_stats.filter(pl.col("complete") == True)
    incomplete_df = final_stats.filter(pl.col("complete") == False)

    complete_records = [
        (row["name"], seqs[row["name"]])
        for row in complete_df.iter_rows(named=True)
    ]

    incomplete_records = [
        (row["name"], seqs[row["name"]])
        for row in incomplete_df.iter_rows(named=True)
    ]


    write_fasta(complete_records, complete_fa_out)
    write_fasta(incomplete_records, incomplete_fa_out)
    print(f"Written complete and incomplete fastas to: {complete_fa_out} and {incomplete_fa_out}")

    # clean up tmp files
    Path(stats_tmp_out).unlink()
    Path(temp_input).unlink()



