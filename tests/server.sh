#!/bin/sh
# Starts an empty server for the tests on this computer: sh server.sh /tmp/mysql-test
# It needs openssl and either mysqld or mariadbd, whose name can be given with MYSQLD=... It cannot run as root. Stop it with: kill $(cat /tmp/mysql-test/pid)
set -e
d=${1:?give a new folder}
port=${2:-3390}
bin=${MYSQLD:-$(command -v mysqld || command -v mariadbd || echo /usr/sbin/mysqld)}
mkdir "$d"
cd "$d"
printf 'p@ss: %%/ü' > password
for name in ca other; do openssl req -x509 -newkey rsa:2048 -nodes -keyout $name.key -out $name.pem -days 3650 -subj "/CN=Test $name" 2>/dev/null; done
openssl req -newkey rsa:2048 -nodes -keyout server.key -out server.csr -subj "/CN=localhost" 2>/dev/null
printf 'subjectAltName=DNS:localhost\nbasicConstraints=CA:FALSE\n' > names
openssl x509 -req -in server.csr -CA ca.pem -CAkey ca.key -CAcreateserial -days 3650 -extfile names -out server.crt 2>/dev/null
kind=$("$bin" --no-defaults --version | grep -qi mariadb && echo mariadb || echo mysql)
p=$(cat password)
{
echo "create database tests character set utf8mb4;"
# One command in each line, MariaDB reads them that way.
with=; [ $kind = mysql ] && with="with caching_sha2_password"
echo "create user tester@'%' identified $with by '$p';"
# MySQL 9 does not have the old way any more.
[ $kind = mysql ] && ! "$bin" --no-defaults --version | grep -q "Ver 9" && with="with mysql_native_password"
echo "create user old_native@'%' identified $with by 'native';"
[ $kind = mysql ] && echo "create user sha@'%' identified with sha256_password by 'sha';"
echo "create user only_tls@'%' identified by 'tls' require ssl;"
echo "create user nobody@'%' identified by '';"
for u in tester old_native only_tls nobody; do echo "grant all on *.* to $u@'%';"; done
[ $kind = mysql ] && echo "grant all on *.* to sha@'%';"
[ $kind = mariadb ] && echo "delete from mysql.global_priv where User = '';"
echo "flush privileges;"
} > first.sql
if [ $kind = mysql ]; then "$bin" --no-defaults --initialize-insecure --datadir="$d/data" ${SHARE:+--lc-messages-dir=$SHARE --character-sets-dir=$SHARE/charsets} 2> init.log
else mkdir data; "${INSTALL_DB:-mariadb-install-db}" --no-defaults --auth-root-authentication-method=normal --datadir="$d/data" ${BASE:+--basedir=$BASE} > init.log 2>&1; fi
echo "exec '$bin' --no-defaults --datadir='$d/data' --port=$port --bind-address=127.0.0.1 --socket='$d/sock' --pid-file='$d/pid' --log-error='$d/log.err' --secure-file-priv='' --ssl-ca='$d/ca.pem' --ssl-cert='$d/server.crt' --ssl-key='$d/server.key' --default-time-zone=+09:00 $([ $kind = mysql ] && echo --mysqlx=OFF) ${SHARE:+--lc-messages-dir=$SHARE --character-sets-dir=$SHARE/charsets}${PLUGINS:+ --plugin-dir=$PLUGINS} \"\$@\"" > run.sh
sh run.sh --init-file="$d/first.sql" > /dev/null 2>&1 &
i=0; while [ ! -S sock ] && [ $i -lt 60 ]; do sleep 1; i=$((i+1)); done
echo "export MYSQL_TEST=$d MYSQL_PORT=$port"
