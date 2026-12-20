#!/bin/bash

echo "======================================================"
echo "🎯 Запуск Postman тестов с IP адресом"
echo "======================================================"
echo "IP адрес: 10.0.2.15"
echo "Время: $(date)"
echo ""

echo "🔍 Проверка доступности через IP..."
echo -n "1. Nginx health: "
curl -s -o /dev/null -w "%{http_code}" --max-time 5 http://10.0.2.15/health && echo "✅" || echo "❌"

echo -n "2. Session auth: "
curl -s -o /dev/null -w "%{http_code}" --max-time 5 -H "Authorization: Basic VXNlcjpxd2VydHk=" \
  http://10.0.2.15/session/api/v1/auth/authorize && echo "✅" || echo "❌"

echo ""
echo "🚀 Запуск Newman тестов с IP 10.0.2.15..."
echo "------------------------------------------------------"

# Запуск Newman
newman run hotel-ip-collection.json \
  --timeout-request 30000 \
  --timeout-script 30000 \
  --delay-request 2000 \
  --reporters cli,html \
  --reporter-html-export "ip-test-report-$(date +%Y%m%d-%H%M%S).html" \
  --suppress-exit-code

RESULT=$?

echo ""
echo "------------------------------------------------------"
echo "📊 Результат:"

if [ $RESULT -eq 0 ]; then
    echo "🎉 ТЕСТЫ УСПЕШНО ПРОЙДЕНЫ!"
    echo "   Отчет: ip-test-report-*.html"
else
    echo "⚠️  ТЕСТЫ ЗАВЕРШЕНЫ С ОШИБКАМИ (код: $RESULT)"
    echo ""
    echo "🔧 Диагностика:"
    echo "   1. Проверьте firewall: sudo ufw status"
    echo "   2. Проверьте, что nginx слушает на всех интерфейсах"
    echo "   3. Проверьте доступность через curl:"
    echo "      curl -v http://10.0.2.15/health"
fi

echo ""
echo "======================================================"