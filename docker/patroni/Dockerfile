FROM postgres:19

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 \
    python3-venv \
    curl \
    pgbackrest \
    && rm -rf /var/lib/apt/lists/*

RUN python3 -m venv /opt/patroni-venv \
    && /opt/patroni-venv/bin/pip install --no-cache-dir --upgrade pip \
    && /opt/patroni-venv/bin/pip install --no-cache-dir "patroni[etcd3]" "psycopg[binary]"

ENV PATH="/opt/patroni-venv/bin:/usr/lib/postgresql/19/bin:${PATH}"

RUN mkdir -p /var/lib/postgresql/patroni_data /etc/patroni \
    && chown -R postgres:postgres /var/lib/postgresql/patroni_data /etc/patroni \
    && chmod 700 /var/lib/postgresql/patroni_data

USER postgres
ENTRYPOINT ["patroni"]
CMD ["/etc/patroni/patroni.yml"]
