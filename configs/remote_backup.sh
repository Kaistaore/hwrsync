#!/bin/bash

# ============================================
# Скрипт удаленного резервного копирования
# UbuntuHW1Desktop (192.168.0.132) -> UbuntuHWRsync (192.168.0.234)
# ============================================

# Настройки
SOURCE_DIR="$HOME/"
REMOTE_USER="backup_user"
REMOTE_HOST="192.168.0.234"  # IP UbuntuHWRsync
REMOTE_MODULE="home_backup"
LOG_FILE="$HOME/backup.log"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

# Файл с паролем
PASSWORD_FILE="$HOME/.rsync_password"

# Функция логирования
log_message() {
    echo "$TIMESTAMP - $1" | tee -a "$LOG_FILE"
}

# Проверка файла с паролем
if [ ! -f "$PASSWORD_FILE" ]; then
    log_message "ERROR: Password file $PASSWORD_FILE not found"
    exit 1
fi

# Установка пароля для rsync
export RSYNC_PASSWORD=$(cat "$PASSWORD_FILE")

# Проверка доступности удаленного хоста
log_message "Checking remote host $REMOTE_HOST..."
if ! ping -c 1 -W 2 $REMOTE_HOST > /dev/null 2>&1; then
    log_message "ERROR: Remote host $REMOTE_HOST is unreachable"
    unset RSYNC_PASSWORD
    exit 1
fi

# Выполнение резервного копирования
log_message "Starting remote backup from $SOURCE_DIR to $REMOTE_HOST::$REMOTE_MODULE"


rsync -avzh \
    --checksum \
    --exclude='.*' \
    --delete \
    --progress \
    "$SOURCE_DIR" \
    "$REMOTE_USER@$REMOTE_HOST::$REMOTE_MODULE/" \
    2>&1 | while read line; do
        log_message "RSYNC: $line"
    done

# Проверка статуса
if [ ${PIPESTATUS[0]} -eq 0 ]; then
    log_message "SUCCESS: Remote backup completed successfully"
else
    log_message "ERROR: Remote backup failed with exit code $?"
    unset RSYNC_PASSWORD
    exit 1
fi

log_message "Remote backup process finished"

# Очистка переменной с паролем
unset RSYNC_PASSWORD
