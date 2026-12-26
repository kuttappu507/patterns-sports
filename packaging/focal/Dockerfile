FROM ubuntu:20.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update -qq && apt-get install -y --no-install-recommends \
    build-essential ca-certificates pkg-config cmake libssl-dev libgtk-3-dev \
    libwebkit2gtk-4.0-dev librsvg2-dev libayatana-appindicator3-dev \
    libxdo-dev file python3 xvfb xauth dbus-x11 xdotool imagemagick fonts-dejavu-core procps valgrind libc6-dbg \
    && rm -rf /var/lib/apt/lists/*
ENV PATH=/rust/bin:$PATH
