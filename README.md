# Домашнее задание к занятию 3 «Резервное копирование»

---

### Задание 1
- Составьте команду rsync, которая позволяет создавать зеркальную копию домашней директории пользователя в директорию /tmp/backup
- Необходимо исключить из синхронизации все директории, начинающиеся с точки (скрытые)
- Необходимо сделать так, чтобы rsync подсчитывал хэш-суммы для всех файлов, даже если их время модификации и размер идентичны в источнике и приемнике.
- На проверку направить скриншот с командой и результатом ее выполнения

### Задание 2
- Написать скрипт и настроить задачу на регулярное резервное копирование домашней директории пользователя с помощью rsync и cron.
- Резервная копия должна быть полностью зеркальной
- Резервная копия должна создаваться раз в день, в системном логе должна появляться запись об успешном или неуспешном выполнении операции
- Резервная копия размещается локально, в директории /tmp/backup
- На проверку направить файл crontab и скриншот с результатом работы утилиты.

---

## Выполненные задачи

---
### Задание 1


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
![](Task1/Task1-1.png)
![](Task1/Task1-2.png)


Проверка отсутствия скрытых папок:

![](Task1/Task1-3.png)

**Вывод:**
В директории /tmp/backup создана зеркальная копия домашней директории. Скрытые папки (.config, .cache) и их содержимое исключены из синхронизации. Параметр --checksum гарантирует проверку по хэш-суммам.

---
### Задание 2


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

Настройка [**Cron**](configs/crontab)

Содержимое скрипта [**remote_backup**](configs/remote_backup.sh):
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

Ручной запуск скрипта:
![](Task2/Task2-3.png)
![](Task2/Task2-4.png)


Лог выполнения [**backup.log**](configs/backup.log)


Содержание резервной копии:

![](Task2/Task2-5.png)

**Вывод:**

- Настроено ежедневное зеркальное резервное копирование домашней директории
- Скрипт корректно логирует все операции в ~/backup.log
- В системном логе /var/log/syslog появляются записи о выполнении
- Параметр --delete гарантирует полную зеркальность копии
- Параметр --checksum обеспечивает проверку по хэш-суммам
 ---
