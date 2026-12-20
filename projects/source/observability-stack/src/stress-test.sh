#!/bin/bash
# Stress test for Hotel Booking platform
# Tests all dashboard metrics: gateway_requests, auth_requests, bookings, rabbitmq messages
# Uses direct service ports as in Postman collection

HOST="192.168.56.10"
SESSION_URL="http://$HOST:8081"
GATEWAY_URL="http://$HOST:8087"
NGINX_URL="http://$HOST"
ITERATIONS=${1:-50}
PARALLEL=${2:-5}

echo "=== Hotel Booking Stress Test ==="
echo "Iterations: $ITERATIONS, Parallel: $PARALLEL"
echo "Session: $SESSION_URL | Gateway: $GATEWAY_URL"
echo ""

# --- 1. Auth requests (auth_requests_total) ---
echo "[1/5] Sending auth requests (direct to session-service:8081)..."
for i in $(seq 1 $ITERATIONS); do
  curl -s -o /dev/null -w "" \
    -H "Authorization: Basic VXNlcjpxd2VydHk=" \
    "$SESSION_URL/api/v1/auth/authorize" &
  [ $(( i % PARALLEL )) -eq 0 ] && wait
done
wait
echo "  Done: $ITERATIONS auth requests"

# --- 2. Get Bearer token (direct from session-service) ---
echo "[2/5] Getting Bearer token from session-service..."
BEARER=$(curl -s -D - -H "Authorization: Basic VXNlcjpxd2VydHk=" \
  "$SESSION_URL/api/v1/auth/authorize" 2>&1 | \
  grep -i "^authorization:" | sed 's/^[Aa]uthorization: *//' | tr -d '\r\n')

if [ -z "$BEARER" ]; then
  echo "  FATAL: Could not get Bearer token from $SESSION_URL"
  echo "  Trying via nginx..."
  BEARER=$(curl -s -D - -H "Authorization: Basic VXNlcjpxd2VydHk=" \
    "$NGINX_URL/api/v1/auth/authorize" 2>&1 | \
    grep -i "^authorization:" | sed 's/^[Aa]uthorization: *//' | tr -d '\r\n')
fi

if [ -z "$BEARER" ]; then
  echo "  FATAL: Could not get Bearer token at all. Exiting."
  exit 1
fi
echo "  Got token: ${BEARER:0:40}..."

# --- 3. Gateway requests - hotels (gateway_requests_total) ---
echo "[3/5] Sending gateway /hotels requests (direct to gateway:8087)..."
for i in $(seq 1 $ITERATIONS); do
  curl -s -o /dev/null -H "Authorization: $BEARER" \
    "$GATEWAY_URL/api/v1/gateway/hotels" &
  [ $(( i % PARALLEL )) -eq 0 ] && wait
done
wait
echo "  Done: $ITERATIONS gateway requests"

# --- 4. Booking requests (bookings_total + rabbitmq_messages_sent_total) ---
echo "[4/5] Attempting booking requests (direct to gateway:8087)..."
HOTEL_UID="9d05ba36-bf8d-11eb-8529-0242ac130003"

# Verify hotel exists
HTTP_CHECK=$(curl -s -o /dev/null -w "%{http_code}" \
  -H "Authorization: $BEARER" \
  "$GATEWAY_URL/api/v1/gateway/hotels/$HOTEL_UID")

if [ "$HTTP_CHECK" != "200" ]; then
  echo "  Hotel $HOTEL_UID not found (HTTP $HTTP_CHECK), fetching list..."
  HOTELS_RESPONSE=$(curl -s -H "Authorization: $BEARER" "$GATEWAY_URL/api/v1/gateway/hotels")
  echo "  Response: ${HOTELS_RESPONSE:0:200}"
  HOTEL_UID=$(echo "$HOTELS_RESPONSE" | python3 -c "
import sys, json
try:
    data = json.load(sys.stdin)
    if isinstance(data, list) and len(data) > 0:
        print(data[0].get('hotelUid', ''))
except: pass
" 2>/dev/null)
fi

if [ -z "$HOTEL_UID" ]; then
  echo "  SKIP: No hotel UID available"
else
  echo "  Using hotel: $HOTEL_UID"

  # Test single booking first
  echo "  Testing single booking..."
  TEST_RESPONSE=$(curl -s -w "\n%{http_code}" -X POST \
    -H "Authorization: $BEARER" \
    -H "Content-Type: application/json" \
    -d "{
      \"hotelUid\": \"$HOTEL_UID\",
      \"room\": 99,
      \"paymentInfo\": \"test_single\",
      \"dateInterval\": {
        \"from\": \"2026-11-01T00:00:00.000000\",
        \"to\": \"2026-11-05T00:00:00.000000\"
      },
      \"roomCost\": 2000
    }" \
    "$GATEWAY_URL/api/v1/gateway/booking" 2>/dev/null)
  TEST_CODE=$(echo "$TEST_RESPONSE" | tail -1)
  TEST_BODY=$(echo "$TEST_RESPONSE" | head -n -1)
  echo "  Test booking result: HTTP $TEST_CODE - ${TEST_BODY:0:150}"

  if [ "$TEST_CODE" = "201" ] || [ "$TEST_CODE" = "200" ]; then
    BOOKING_COUNT=$(( ITERATIONS / 5 ))
    SUCCESS=1
    FAIL=0
    for i in $(seq 1 $BOOKING_COUNT); do
      DAY_FROM=$(( (i % 28) + 1 ))
      DAY_TO=$(( DAY_FROM + 3 ))
      MONTH=$(( (i % 6) + 4 ))
      ROOM=$(( (i % 50) + 1 ))
      RESPONSE=$(curl -s -w "\n%{http_code}" -X POST \
        -H "Authorization: $BEARER" \
        -H "Content-Type: application/json" \
        -d "{
          \"hotelUid\": \"$HOTEL_UID\",
          \"room\": $ROOM,
          \"paymentInfo\": \"card_stress_$i\",
          \"dateInterval\": {
            \"from\": \"2026-$(printf '%02d' $MONTH)-$(printf '%02d' $DAY_FROM)T00:00:00.000000\",
            \"to\": \"2026-$(printf '%02d' $MONTH)-$(printf '%02d' $DAY_TO)T00:00:00.000000\"
          },
          \"roomCost\": $(( (RANDOM % 5000) + 1000 ))
        }" \
        "$GATEWAY_URL/api/v1/gateway/booking" 2>/dev/null)
      HTTP_CODE=$(echo "$RESPONSE" | tail -1)
      if [ "$HTTP_CODE" = "201" ] || [ "$HTTP_CODE" = "200" ]; then
        SUCCESS=$((SUCCESS + 1))
      else
        FAIL=$((FAIL + 1))
        if [ $FAIL -le 3 ]; then
          BODY=$(echo "$RESPONSE" | head -n -1)
          echo "  Booking #$i failed (HTTP $HTTP_CODE): ${BODY:0:150}"
        fi
      fi
    done
    echo "  Done: $((BOOKING_COUNT + 1)) bookings ($SUCCESS ok, $FAIL failed)"
  else
    echo "  SKIP: Test booking failed, not sending more"
  fi
fi

# --- 5. Heavy load burst for CPU/RAM metrics ---
echo "[5/5] Sending burst of rapid requests for CPU load..."
BURST=$(( ITERATIONS * 3 ))
for i in $(seq 1 $BURST); do
  curl -s -o /dev/null "$GATEWAY_URL/api/v1/gateway/hotels" &
  curl -s -o /dev/null -H "Authorization: Basic VXNlcjpxd2VydHk=" \
    "$SESSION_URL/api/v1/auth/authorize" &
  [ $(( i % PARALLEL )) -eq 0 ] && wait
done
wait
echo "  Done: $((BURST * 2)) burst requests"

echo ""
echo "=== Stress test complete ==="
echo ""
echo "Wait 30-60 seconds for Prometheus to scrape, then check Grafana."
