FROM ubuntu:20.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y \
    iproute2 \
    net-tools \
    iputils-ping \
    rsyslog \
    auditd \
    && rm -rf /var/lib/apt/lists/*

COPY config/rsyslog.conf /etc/rsyslog.d/50-forwarder.conf
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]