FROM condaforge/miniforge3:26.7.2-0
# This is ~413MG
#RUN mamba install -y bioconda::nextflow && mamba clean --all --yes # 696 MB

#WORKDIR /opt/TEamo

#COPY nextflow nextflow
COPY TEamo.yml TEamo.yml
#COPY HiTE/environment.yml HiTE/environment.yml

# > 1288 seconds (~21min aprox), 17.6GB
# RUN nextflow run nextflow/nf_modules/install.nf -c nextflow/nextflow.config && mamba clean --all --yes 

# ~340s (~6min), ~10GB
RUN mamba create -f TEamo.yml && mamba clean --all --yes


#FROM condaforge/miniforge3:latest

#COPY --from=builder /tmp/nextflow-conda.tar /tmp/nextflow-conda.tar

# COPY --from=builder /opt/conda /opt/conda
# COPY --from=builder /root/.nextflow/conda /root/.nextflow/conda

# 787MB #this must go to the last step as the source code is going to change and the configure is the most expensive part during the installation
COPY . /opt/TEamo 
WORKDIR /opt/TEamo

# Add TE+Aid to path
ENV PATH="$PATH:/opt/TEamo/TE-Aid/"

RUN echo "conda activate TEamo" >> /root/.bashrc

# Minimal install (TEamo env only): configures Heliano, TE-Aid and MCHelper databases.
# The TEamo env already exists, so it is not recreated.
RUN bash configure.sh
RUN mamba run -n TEamo npm install --prefix node

EXPOSE 3001

RUN mkdir /data && ln -s /data /opt/TEamo/data

ENTRYPOINT ["conda", "run", "--no-capture-output", "-n", "TEamo", "bash", "run_app.sh"]

# Layer export: >200s