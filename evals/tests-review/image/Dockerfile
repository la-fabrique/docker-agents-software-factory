# The environment of the evaluated agent: a small GitHub, with one repository (acme/shop) and its pull requests.
# See ../README.md.
FROM python:3.14-slim
RUN apt-get update && apt-get install -y --no-install-recommends git jq && rm -rf /var/lib/apt/lists/*
COPY gh /usr/local/bin/gh
COPY . /tmp/source
RUN bash /tmp/source/build-repository.sh && rm -r /tmp/source
