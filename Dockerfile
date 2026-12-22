# Base image pinned by digest for stable layer reuse.
# Bump this digest to pull in base updates.
ARG BASE_IMAGE=docker.io/debian:bookworm@sha256:2c037a04925515fdd6ea85ea14a682d0e79931f5e9f5d07b6dbfc6ba12f9e858

FROM ${BASE_IMAGE} AS slidefactory-files

ARG VERSION=git

ADD LICENSE /slidefactory/
ADD fonts/ /slidefactory/fonts/
ADD theme/ /slidefactory/theme/
ADD slidefactory.py /slidefactory/

# Remove possible temporary files
RUN find /slidefactory -name '*~' -delete
RUN find /slidefactory -name '.*' -delete

# Fix permissions
RUN chmod 755 /slidefactory && \
    find /slidefactory -type d -exec chmod 755 {} \; && \
    find /slidefactory -type f -exec chmod 644 {} \; && \
    chmod 755 /slidefactory/slidefactory.py

# Stamp the version (branch or tag) into the script
RUN sed -i "s/^VERSION = .*/VERSION = \"$VERSION\"/" /slidefactory/slidefactory.py


FROM ${BASE_IMAGE}

ENV DEBIAN_FRONTEND=noninteractive

# General packages
RUN apt-get update -qy && \
    apt-get install -qy --no-install-recommends \
      ca-certificates \
      git \
      fonts-freefont-otf \
      fonts-liberation \
      python3 \
      python3-pandocfilters \
      python3-yaml \
      tar \
      wget \
      zip unzip \
      && \
    apt-get clean

# Dependencies of chromium
RUN apt-get update -qy && \
    apt-get install -qy --no-install-recommends \
      chromium \
      && \
    apt-get remove -qy \
      chromium \
      chromium-common \
      && \
    apt-get clean

# Fonts
RUN FONT_DIR=NunitoSans && \
    mkdir -p /slidefactory/fonts/$FONT_DIR && \
    wget https://github.com/googlefonts/NunitoSans/archive/refs/heads/main.zip -O tmp.zip && \
    unzip -j tmp.zip 'NunitoSans-main/fonts/ttf/*' -d /slidefactory/fonts/$FONT_DIR && \
    unzip -j tmp.zip 'NunitoSans-main/OFL.txt' -d /slidefactory/fonts/$FONT_DIR && \
    rm tmp.zip


RUN FONT_DIR=Inconsolata && \
    mkdir -p /slidefactory/fonts/$FONT_DIR && \
    wget https://github.com/googlefonts/Inconsolata/archive/refs/tags/v3.000.zip -O tmp.zip && \
    unzip -j tmp.zip 'Inconsolata-3.000/fonts/ttf/Inconsolata-*' -x '*Condensed*' '*Expanded*' -d /slidefactory/fonts/$FONT_DIR && \
    unzip -j tmp.zip 'Inconsolata-3.000/OFL.txt' -d /slidefactory/fonts/$FONT_DIR && \
    rm tmp.zip

# Reveal.js
RUN wget https://github.com/hakimel/reveal.js/archive/refs/tags/4.4.0.zip -O tmp.zip && \
    unzip tmp.zip 'reveal.js-4.4.0/LICENSE' -d /slidefactory && \
    unzip tmp.zip 'reveal.js-4.4.0/dist/*' -d /slidefactory && \
    unzip tmp.zip 'reveal.js-4.4.0/plugin/*' -d /slidefactory && \
    rm -f tmp.zip

# MathJax
RUN wget https://github.com/mathjax/MathJax/archive/refs/tags/3.2.2.zip -O tmp.zip && \
    unzip tmp.zip 'MathJax-3.2.2/LICENSE' -d /slidefactory && \
    unzip tmp.zip 'MathJax-3.2.2/es5/tex-chtml-full.js' -d /slidefactory && \
    unzip tmp.zip 'MathJax-3.2.2/es5/tex-svg-full.js' -d /slidefactory && \
    unzip tmp.zip 'MathJax-3.2.2/es5/input/tex/extensions/*' -d /slidefactory && \
    unzip tmp.zip 'MathJax-3.2.2/es5/output/chtml/fonts/woff-v2/*' -d /slidefactory && \
    unzip tmp.zip 'MathJax-3.2.2/es5/adaptors/*' -d /slidefactory && \
    rm -f tmp.zip

# Pandoc
# TARGETARCH is provided automatically by buildx (amd64, arm64, ...)
ARG TARGETARCH
RUN wget https://github.com/jgm/pandoc/releases/download/2.19.2/pandoc-2.19.2-1-${TARGETARCH}.deb -O tmp.deb && \
    dpkg -i tmp.deb && \
    rm -f tmp.deb

# Chromium
RUN apt-get update -qy && \
    apt-get install -qy --no-install-recommends \
      chromium \
      && \
    apt-get clean

# Fix pandoc filters calling python;
# Move this higher up when updating earlier blobs
RUN apt-get update -qy && \
    apt-get install -qy --no-install-recommends \
      python-is-python3 \
      && \
    apt-get clean

# Install ghostscript;
# Move this higher up when updating earlier blobs
RUN apt-get update -qy && \
    apt-get install -qy --no-install-recommends \
      ghostscript\
      && \
    apt-get clean

# Install extra fonts;
# Move this higher up when updating earlier blobs
RUN apt-get update -qy && \
    apt-get install -qy --no-install-recommends \
      fonts-croscore \
      fonts-crosextra-carlito \
      fonts-crosextra-caladea \
      fonts-dejavu \
      fonts-noto-core \
      fonts-noto-mono \
      && \
    apt-get clean

COPY --from=slidefactory-files /slidefactory/ /slidefactory/

# Create executable
RUN echo '#!/bin/sh\n\
exec python3 /slidefactory/slidefactory.py "$@"\n\
' > /usr/bin/slidefactory && \
    chmod a+x /usr/bin/slidefactory

RUN mkdir /work

WORKDIR /work

ENTRYPOINT ["slidefactory"]
CMD ["-h"]
