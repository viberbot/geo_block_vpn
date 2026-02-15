FROM alpine:latest
RUN apk add --no-cache sniproxy curl
COPY sniproxy.conf /etc/sniproxy.conf
CMD ["sniproxy", "-c", "/etc/sniproxy.conf", "-f"]