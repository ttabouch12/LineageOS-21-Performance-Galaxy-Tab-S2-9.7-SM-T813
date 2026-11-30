FROM ubuntu:20.04
ENV DEBIAN_FRONTEND=noninteractive
RUN dpkg --add-architecture i386 && apt-get update && apt-get install -y build-essential bc bison flex libssl-dev python2 python3 git device-tree-compiler cpio lz4 kmod wget unzip gcc-multilib libc6-i386 lib32z1 libfdt-dev && rm -rf /var/lib/apt/lists/* && ln -sf /usr/bin/python2 /usr/bin/python
WORKDIR /w
