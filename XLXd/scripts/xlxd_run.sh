#!/command/with-contenv sh

PIDFILE="/var/log/xlxd.pid"
XMLFILE="/var/log/xlxd.xml"
IP=${XLXD_LISTEN_IP:-$( hostname -i | awk '{ print $1 }' )}
AMBED=${AMBED:-ambed}

if [ -z ${XLXNUM:-} ]; then
  echo "XLXNUM is not set"
  exit 1
fi
# xlxd 2.7 refuses to start unless the callsign is XLX + 3 letters / digits (any case)
if ! echo "${XLXNUM}" | grep -qiE '^XLX[A-Za-z0-9]{3}$'; then
  echo "XLXNUM '${XLXNUM}' must be XLX followed by 3 letters or digits, e.g. XLX349"
  exit 1
fi

# xlxd falls back to 0.0.0.0 (itself) when the transcoder host doesn't resolve - say so loudly
if ! echo "${AMBED}" | grep -qE '^[0-9.]+$' && ! getent hosts "${AMBED}" > /dev/null 2>&1; then
  echo "WARNING : AMBED host '${AMBED}' does not resolve - transcoding is disabled. set AMBED to the ambed service / container name"
fi

# check for modified config files
cp -p /config/*.* ${XLXD_DIR}

# optional NXDN / P25 / YSF reflector peers (e.g. the nxdnreflector / p25reflector / ysfreflector containers in the stack)
# NXDN_PEER / P25_PEER / YSF_PEER = "<number> <host>:<port> <module>", added to xlxd.interlink when *_PEER_ENABLED is on
. /etc/s6-overlay/scripts/dashboard-env.sh
INTERLINK="${XLXD_DIR}/xlxd.interlink"
touch "${INTERLINK}"
add_peer() { # <prefix NX|P25|YSF> <enabled> <"number host:port module"> <name>
  [ "$2" = "true" ] || return 0
  PREFIX=$1; NAME=$4; PEER=$3
  MAX=65535; [ "${PREFIX}" = "YSF" ] && MAX=99999 # NXDN / P25 ids are 16-bit, YSF registry ids 5 digits
  set -- ${PEER} # split the peer string
  if [ $# -ne 3 ]; then
    echo "WARNING : ${NAME}='${PEER}' needs '<number> <host>:<port> <module>' - not peering"; return 0
  fi
  NUM=$1; HOSTPORT=$2; MOD=$3
  case "${NUM}" in ""|*[!0-9]*) echo "WARNING : ${NAME} number '${NUM}' is not a number - not peering"; return 0 ;; esac
  if [ "${NUM}" -lt 1 ] || [ "${NUM}" -gt "${MAX}" ]; then
    echo "WARNING : ${NAME} number '${NUM}' is outside 1-${MAX} - not peering"; return 0
  fi
  case "${HOSTPORT}" in *?:[0-9]*) ;; *) echo "WARNING : ${NAME} '${HOSTPORT}' is not <host>:<port> - not peering"; return 0 ;; esac
  case "${MOD}" in [A-Z]) ;; *) echo "WARNING : ${NAME} module '${MOD}' is not A-Z - not peering"; return 0 ;; esac
  ID=$(printf '%s%05d' "${PREFIX}" "${NUM}")
  if grep -q "^${ID}[[:blank:]]" "${INTERLINK}"; then
    echo "${ID} is already in /config/xlxd.interlink - leaving it as is"; return 0
  fi
  echo "${ID} ${HOSTPORT} ${MOD}" >> "${INTERLINK}"
  echo "peering ${ID} ${HOSTPORT} on module ${MOD}"
}
add_peer NX "$(env_bool "${NXDN_PEER_ENABLED:-}" false NXDN_PEER_ENABLED)" "${NXDN_PEER:-}" NXDN_PEER
add_peer P25 "$(env_bool "${P25_PEER_ENABLED:-}" false P25_PEER_ENABLED)" "${P25_PEER:-}" P25_PEER
add_peer YSF "$(env_bool "${YSF_PEER_ENABLED:-}" false YSF_PEER_ENABLED)" "${YSF_PEER:-}" YSF_PEER

# restore xml file to preserve historical data and allow dashboard to start immediately
cp -p /config/log/xlxd.xml ${XMLFILE}

# download the dmrid.dat from the XLXAPI server to the xlxd folder
curl -L -s -o ${XLXD_DIR}/dmrid.dat http://xlxapi.rlx.lu/api/exportdmr.php

# Create pid file for service uptime dashboard class (xlxd 2.7 also writes it itself)
touch ${PIDFILE}

## xlxd 2.7 takes its settings from an ini file (xlxd /xlxd/xlxd.ini) - callsign, listen IP and transcoder too
##   XLXD_CONFIG=<path>  use your own ini as is (ex: a mounted /config/xlxd.ini) - set CALLSIGN and TRANSCODER_HOST in it
##   otherwise /xlxd/xlxd.ini is written here at every start :
##     [Reflector] CALLSIGN = XLXNUM, LISTEN_IP = XLXD_LISTEN_IP (default the container's IP), TRANSCODER_HOST = AMBED
##     [YSF] AUTOLINK_MODULE = XLXD_YSF_AUTOLINK_MODULE (default G), [IMRS] AUTOLINK_MODULE = XLXD_IMRS_AUTOLINK_MODULE (default A)
##     every other key: XLXD_<KEY> ([Network], [Ports], [Gain]), XLXD_YSF_<KEY> ([YSF]), XLXD_DPLUS_<KEY> ([DPlus])
##     or XLXD_JSON_<KEY> ([JSON]), ex: XLXD_YSF_TO_DMR=7, XLXD_JSON_ENABLE=1
##   the file is root-only (it can hold XLXD_JSON_APIKEY)
##   a key left out uses xlxd's default, see /xlxd/xlxd.ini.dist ; bad values are logged and ignored by xlxd
## xlxd re-reads the ini every 3 minutes ; [Reflector] CALLSIGN / LISTEN_IP, [Ports] and [Files] need a restart
if [ -n "${XLXD_CONFIG:-}" ]; then
  if [ ! -r "${XLXD_CONFIG}" ]; then
    echo "xlxd: XLXD_CONFIG=${XLXD_CONFIG} is not readable"
    exit 1
  fi
  echo "xlxd: using ${XLXD_CONFIG}"
  exec /xlxd/xlxd "${XLXD_CONFIG}"
fi

INI=${XLXD_DIR}/xlxd.ini
rm -f ${INI}
umask 077
[ -z "${IP}" ] && echo "xlxd: WARNING no container IP found - xlxd listens on 0.0.0.0 - set XLXD_LISTEN_IP"
ini_keys() { # <env prefix> <KEY ...> : KEY=value for every set <prefix><KEY>, newlines stripped
  PREFIX=$1; shift
  for KEY in "$@"; do
    VALUE=$( printenv "${PREFIX}${KEY}" | tr -d '\r\n' )
    [ -n "${VALUE}" ] && echo "${KEY}=${VALUE}"
  done
  return 0
}
{
  echo "## written by the xlxd service at start from the environment - edits are lost on restart"
  echo "## keys left out use xlxd's defaults, see ${XLXD_DIR}/xlxd.ini.dist"
  echo "[Reflector]"
  echo "CALLSIGN=${XLXNUM}"
  [ -n "${IP}" ] && echo "LISTEN_IP=${IP}"
  echo "TRANSCODER_HOST=${AMBED}"
  echo "[Network]"
  ini_keys XLXD_ DSCP_MARKING_ENABLE DSCP_VALUE
  echo "[DPlus]"
  ini_keys XLXD_DPLUS_ PEER_LOGIN_CALLSIGN
  echo "[Ports]"
  ini_keys XLXD_ DEXTRA_PORT DPLUS_PORT DCS_PORT XLX_PORT DMRPLUS_PORT DMRMMDVM_PORT YSF_PORT IMRS_PORT M17_PORT \
                 G3_PRESENCE_PORT G3_CONFIG_PORT G3_DV_PORT JSON_PORT TRANSCODER_PORT
  echo "[YSF]"
  echo "AUTOLINK_MODULE=$( printf '%s' "${XLXD_YSF_AUTOLINK_MODULE:-G}" | tr -d '\r\n' )"
  ini_keys XLXD_YSF_ AUTOLINK_ENABLE DEFAULT_NODE_TX_FREQ DEFAULT_NODE_RX_FREQ
  echo "[IMRS]"
  echo "AUTOLINK_MODULE=$( printf '%s' "${XLXD_IMRS_AUTOLINK_MODULE:-A}" | tr -d '\r\n' )"
  echo "[JSON]"
  ini_keys XLXD_JSON_ ENABLE BIND_IP APIKEY
  echo "[Gain]"
  ini_keys XLXD_ YSF_TO_DMR DMR_TO_YSF NXDN_TO_DMR DMR_TO_NXDN
} > ${INI}
umask 022

# start xlxd in the foreground
exec /xlxd/xlxd ${INI}
