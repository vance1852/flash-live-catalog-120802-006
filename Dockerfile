FROM node:22.14.0-bookworm-slim@sha256:1c18d9ab3af4585870b92e4dbc5cac5a0dc77dd13df1a5905cea89fc720eb05b
RUN apt-get update \
    && apt-get install -y --no-install-recommends iverilog=11.0-1.1+b1 yosys=0.23-6 \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /project
RUN chown node:node /project
COPY --chown=node:node . .
USER node
CMD ["sh", "lab/bench.sh", "synth"]
