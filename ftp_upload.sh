#!/bin/bash

# FTP přihlašovací údaje
# jsou v souboru ftp.env vedle skriptu (není v gitu, vzor je ftp.env.example)
ENV_FILE="$(dirname "$(readlink -f "$0")")/ftp.env"
if [ ! -r "$ENV_FILE" ]; then
    echo "ERROR: Chybí $ENV_FILE" >&2
    exit 1
fi
. "$ENV_FILE"
FTP_HOST="${RMOB_FTP_HOST:?}"
FTP_USER="${RMOB_FTP_USER:?}"
FTP_PASS="${RMOB_FTP_PASS:?}"

# Zdrojová složka se soubory
ZDROJOVA_SLOZKA="/storage/bolidozor/support/rmob/"

# Log soubor
LOG_FILE="/var/log/rmob_upload.log"

# Aktuální měsíc a rok (UTC)
MESIC=$(date -u +%m)
ROK=$(date -u +%Y)

# Funkce pro logování
log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Kontrola zdrojové složky
if [ ! -d "$ZDROJOVA_SLOZKA" ]; then
    log_message "ERROR: Zdrojová složka neexistuje: $ZDROJOVA_SLOZKA"
    exit 1
fi

cd "$ZDROJOVA_SLOZKA" || exit 1

# Najdi soubory k uploadu
TXT_FILES=(*_${MESIC}${ROK}rmob.TXT)
JPG_FILES=(*_${MESIC}${ROK}.jpg)

# Kontrola, zda existují soubory
if [ ! -e "${TXT_FILES[0]}" ] && [ ! -e "${JPG_FILES[0]}" ]; then
    log_message "WARNING: Žádné soubory k uploadu pro ${MESIC}/${ROK}"
    exit 0
fi

log_message "START: Zahajuji upload pro ${MESIC}/${ROK}"

# Počítadla
SUCCESS_COUNT=0
FAIL_COUNT=0

# Funkce pro upload jednoho souboru
upload_file() {
    local file="$1"
    local remote_path="$2"
    
    if [ ! -f "$file" ]; then
        return 1
    fi
    
    # Upload s curl - 3 pokusy, timeout 60s
    curl --ftp-create-dirs \
         --user "${FTP_USER}:${FTP_PASS}" \
         --upload-file "$file" \
         --retry 3 \
         --retry-delay 5 \
         --connect-timeout 10 \
         --max-time 45 \
         --silent \
         --show-error \
         "ftp://${FTP_HOST}/${remote_path}" 2>&1
    
    return $?
}

# Upload TXT souborů
for file in "${TXT_FILES[@]}"; do
    if [ -f "$file" ]; then
        log_message "Uploading: $file"
        if upload_file "$file" "$(basename "$file")"; then
            log_message "SUCCESS: $file"
            ((SUCCESS_COUNT++))
        else
            log_message "FAILED: $file"
            ((FAIL_COUNT++))
        fi
    fi
done

# Upload JPG souborů
for file in "${JPG_FILES[@]}"; do
    if [ -f "$file" ]; then
        log_message "Uploading: $file"
        if upload_file "$file" "$(basename "$file")"; then
            log_message "SUCCESS: $file"
            ((SUCCESS_COUNT++))
        else
            log_message "FAILED: $file"
            ((FAIL_COUNT++))
        fi
    fi
done

# Závěrečná zpráva
log_message "DONE: Úspěšně: $SUCCESS_COUNT, Selhalo: $FAIL_COUNT"

if [ $FAIL_COUNT -gt 0 ]; then
    exit 1
fi

exit 0
