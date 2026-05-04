# Домашнее задание к занятию 3 «Резервное копирование»

## Выполненные задачи

---
### Задание 1. Зеркальная копия домашней директории с помощью rsync

**Условие:**
- Создать зеркальную копию домашней директории пользователя в `/tmp/backup`
- Исключить из синхронизации все директории, начинающиеся с точки (скрытые)
- Rsync должен подсчитывать хэш-суммы для всех файлов, даже если время модификации и размер идентичны

**Команда:**
```bash
rsync -avzh --checksum --exclude='.*' ~/ /tmp/backup/
```
**Параметры команды:**
```
Параметр	      Описание
-a	            Архивный режим (сохраняет права, ссылки, временные метки)
-v	            Подробный вывод (verbose)
-z	            Сжатие при передаче
-h	            Человеко-читаемый формат размеров
--checksum	    Проверка хэш-сумм (игнорирует время и размер файла)
--exclude='.*'	Исключает все файлы и папки, начинающиеся с точки
```

**Подготовка тестовых данных**

К уже имеющимся на ВМ файлам, мы добавляем файлы для задания:
```
# Создание обычных папок и файлов
mkdir -p ~/Documents ~/Downloads ~/Pictures
echo "Важный документ" > ~/Documents/doc1.txt
echo "Загрузка" > ~/Downloads/file.zip
echo "Фото" > ~/Pictures/photo.jpg
echo "Домашний файл" > ~/homefile.txt

# Создание скрытых папок (должны исключиться)
mkdir -p ~/.config ~/.cache
echo "конфиг" > ~/.config/settings.conf
echo "кэш" > ~/.cache/data.cache
```

**Результат выполнения:**
![](Task1/task1-1.png)
![](Task1/task1-2.png)

Проверка отсутствия скрытых папок:
![](Task1/task1-3.png)

**Вывод:**
В директории /tmp/backup создана зеркальная копия домашней директории. Скрытые папки (.config, .cache) и их содержимое исключены из синхронизации. Параметр --checksum гарантирует проверку по хэш-суммам.

---
### Задание 2. Регулярное резервное копирование с помощью rsync и cron

**Условие:**
- Написать скрипт для резервного копирования домашней директории
- Настроить ежедневное выполнение через cron
- Резервная копия должна быть полностью зеркальной
- В системном логе должна появляться запись об успешном или неуспешном выполнении
- Резервная копия размещается локально в /tmp/backup

**Скрипт резервного копирования:**

```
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
```

Настройка прав:

```
chmod +x ~/scripts/backup.sh
```

Настройка Cron:

[**Конфигурационный файл**](configs/crontab)

Результаты проверки:

Содержимое скрипта backup.sh:
[**Конфигурационный файл**](configs/remote_backup.sh)

Ручной запуск скрипта:
![](Task2/task2-3.png)
![](Task2/task2-4.png)

Содержание резервной копии:

```
shilden@UbuntuHW1Desktop:~$ ls -la /tmp/backup/
итого 67460
drwxr-x--- 17 shilden shilden     4096 мая  4 18:09 .
drwxrwxrwt 22 root    root        4096 мая  4 19:38 ..
drwxrwxr-x  2 shilden shilden     4096 мар  2 20:50 ansible-project
-rwxrwx---  1 shilden shilden     2474 мар  2 15:04 authorized_key.json
-rw-rw-r--  1 shilden shilden    18636 мая  4 18:05 backup.log
-rw-rw-r--  1 shilden shilden     1131 мая  4 18:04 crontab_rsync_task.txt
drwxr-xr-x  2 shilden shilden     4096 мар  2 17:32 Desktop
drwxrwxr-x  3 shilden shilden     4096 мар 13 21:49 devops-hw
drwxr-xr-x  2 shilden shilden     4096 мая  4 18:09 Documents
drwxr-xr-x  3 shilden shilden     4096 мар 13 17:04 Downloads
drwxrwxr-x  3 shilden shilden     4096 мар  6 16:00 git-hw
-rw-rw-r--  1 shilden shilden       41 мар  6 15:28 git.txt
-rw-rw-r--  1 shilden shilden 68972532 июл  2  2024 go1.22.5.linux-amd64.tar.gz
drwxr-xr-x  2 shilden shilden     4096 мар  2 17:32 Music
drwxr-xr-x  2 shilden shilden     4096 мар  2 17:32 Pictures
drwxr-xr-x  2 shilden shilden     4096 мар  2 17:32 Public
drwxrwxr-x  2 shilden shilden     4096 мая  4 17:59 scripts
drwx------  5 shilden shilden     4096 мар  2 18:43 snap
drwxr-xr-x  2 shilden shilden     4096 мар  2 17:32 Templates
drwxrwxr-x  2 shilden shilden     4096 мар  2 22:42 terraform-projects
drwxr-xr-x  2 shilden shilden     4096 мар  2 17:32 Videos
drwxrwxr-x  3 shilden shilden     4096 мар  2 20:17 yandex-cloud
```

Лог выполнения backup.log:
[**Конфигурационный файл**](configs/backup.log)

