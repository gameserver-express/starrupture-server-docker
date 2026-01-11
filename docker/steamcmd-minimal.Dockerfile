#   SteamCMD Minimal Docker Image.
#   Copyright (C) 2021-2022 Renegade-Master [renegade.master.dev@protonmail.com]
#
#   This program is free software: you can redistribute it and/or modify
#   it under the terms of the GNU General Public License as published by
#   the Free Software Foundation, either version 3 of the License, or
#   (at your option) any later version.
#
#   This program is distributed in the hope that it will be useful,
#   but WITHOUT ANY WARRANTY; without even the implied warranty of
#   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#   GNU General Public License for more details.
#
#   You should have received a copy of the GNU General Public License
#   along with this program.  If not, see <https://www.gnu.org/licenses/>.

#######################################################################
#   Author: Renegade-Master
#   Description: Base image for a Steam CMD minimal install.
#   License: GNU General Public License v3.0 (see LICENSE)
#######################################################################
#   2026 modified by: Gameserver Express UG (haftungsbeschränkt)
#######################################################################

# Base Image
ARG BASE_IMAGE="docker.io/ubuntu:24.04"


# Download a small base image to start with
FROM ${BASE_IMAGE} as downloader

# Install Steam dependencies
RUN dpkg --add-architecture i386 \
    && apt-get update && apt-get autoremove -y \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        libsdl2-2.0-0:i386 \
        wget

# Set local working directory
WORKDIR /app

# Download and extract Steam
RUN wget "https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz" \
    && tar -zxf steamcmd_linux.tar.gz \
    && rm steamcmd_linux.tar.gz

# Start again with a small base image
FROM ${BASE_IMAGE} as installer

ENV USER=ubuntu
ENV STEAMDIR="/home/${USER}/.local/steamcmd"
ENV PATH="$STEAMDIR:$PATH"

LABEL com.gameserver-express.docker-starrupture.authors="Gameserver-Express" \
    com.gameserver-express.docker-starrupture.source-repository="https://github.com/gameserver-express/starrupture-server-docker" \
    com.gameserver-express.docker-starrupture.image-repository="https://hub.docker.com/r/gameserverexpress/starrupture-server"


# Install Steam dependencies, trim image bloat
RUN apt-get update && apt-get autoremove -y \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        lib32stdc++6 \
        musl \
        dumb-init \
    && apt-get remove --purge --auto-remove -y \
    && rm -rf /var/lib/apt/lists/*


# Copy the Steam installation from the previous build stage
COPY --from=downloader --chown=1000:1000 /app/ ${STEAMDIR}

# Copy only the essential libraries required for Steam to function
COPY --from=downloader [ \
    "/usr/lib/i386-linux-gnu/libthread_db.so.1", \
    "/usr/lib/i386-linux-gnu/libSDL2-2.0.so.0.3000.0", \
    "/usr/lib/i386-linux-gnu/" \
]

# Link the libraries and executables so that they can be found
RUN mkdir -p /home/steam/.steam/sdk64 \
    && ln -s /usr/lib/i386-linux-gnu/libSDL2-2.0.so.0.3000.0 /usr/lib/i386-linux-gnu/libSDL2-2.0.so.0 \
    && ln -s /home/steam/linux64/steamclient.so /home/steam/.steam/sdk64/steamclient.so

WORKDIR /home/${USER}

COPY start.sh .

ENTRYPOINT [ "dumb-init" ]
CMD ["bash","-c", "./start.sh" ]