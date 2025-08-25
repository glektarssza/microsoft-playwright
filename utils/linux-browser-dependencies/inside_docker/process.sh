#!/usr/bin/env bash
set -e
set +x

# Forward declare variables
declare PAC_MNGR PAC_MNGR_INSTALL PAC_MNGR_UPDATE PAC_MNGR_UPDATE_FILE_DB
declare PAC_MNGR_FILE OS_TYPE OUTPUT_FILENAME

# Figure out our Linux OS type (Debian, Ubuntu, etc.)
OS_TYPE="$(cat /etc/os-release | awk -F= '{if ($1 == "ID") {print $2;}}')"

echo "OS type is ${OS_TYPE}"

# Define what package manager we should use based on our OS type
case "${OS_TYPE}" in
  "arch")
    PAC_MNGR="pacman"
    PAC_MNGR_FILE="pacman"
    PAC_MNGR_UPDATE="-S --refresh --noconfirm"
    PAC_MNGR_INSTALL="-S --noconfirm"
    PAC_MNGR_UPDATE_FILE_DB="-F --refresh --noconfirm"
  ;;
  *)
    PAC_MNGR="apt"
    PAC_MNGR_FILE="apt-file"
    PAC_MNGR_UPDATE="update"
    PAC_MNGR_INSTALL="install --assume-yes --no-install-recommends"
    PAC_MNGR_UPDATE_FILE_DB="update"
    export DEBIAN_FRONTEND="noninteractive"
  ;;
esac
export TZ=America/Los_Angeles

# Install the NodeJS custom distribution source list on non-Arch Linux systems
if [[ "${OS_TYPE}" != "arch" ]]; then
    ${PAC_MNGR} ${PAC_MNGR_UPDATE} && \
      ${PAC_MNGR} ${PAC_MNGR_INSTALL} ca-certificates curl gnupg && \
      mkdir -p /etc/apt/keyrings && \
      curl -sL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg && \
      echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_20.x nodistro main" >> /etc/apt/sources.list.d/nodesource.list
fi

# Install NodeJS using the system package manager
${PAC_MNGR} ${PAC_MNGR_UPDATE} && \
  ${PAC_MNGR} ${PAC_MNGR_INSTALL} nodejs

# Install apt-file on non-Arch Linux systems
if [[ "${OS_TYPE}" != "arch" ]]; then
  ${PAC_MNGR} ${PAC_MNGR_UPDATE} && \
    ${PAC_MNGR} ${PAC_MNGR_INSTALL} ${PAC_MNGR_FILE} && \
    ${PAC_MNGR_FILE} ${PAC_MNGR_UPDATE_FILE_DB}
else
  ${PAC_MNGR} ${PAC_MNGR_INSTALL} npm
  ${PAC_MNGR_FILE} ${PAC_MNGR_UPDATE_FILE_DB}
fi

# Install tip-of-tree playwright-core and browsers
mkdir /root/tmp && cd /root/tmp && npm init -y && npm i /root/hostfolder/playwright-core.tar.gz && npx playwright-core install

cp /root/hostfolder/inside_docker/list_dependencies.js /root/tmp/list_dependencies.js

OUTPUT_FILENAME="RUN_RESULT"
if [[ -n $1 ]]; then
  OUTPUT_FILENAME=$1
fi

# Generate the output
node list_dependencies.js | tee "/root/hostfolder/${OUTPUT_FILENAME}"
