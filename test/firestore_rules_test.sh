#!/bin/bash
# Run: firebase emulators:start --only firestore --project demo-rules  (then this script)
# Exercises firestore.rules on the emulator via REST (unauthenticated, like the app).
B="http://127.0.0.1:8080/v1/projects/demo-rules/databases/(default)/documents"
pass=0; fail=0
check() { # name expected(allow|deny) method path body
  local code
  code=$(curl -s -o /dev/null -w "%{http_code}" -X "$3" "$B/$4" -H 'Content-Type: application/json' ${5:+-d "$5"})
  local got=deny; [[ "$code" == 200 ]] && got=allow
  if [[ "$got" == "$2" ]]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL $1: expected $2 got $got ($code)"; fi
}
S(){ echo "{\"stringValue\":\"$1\"}"; }; I(){ echo "{\"integerValue\":\"$1\"}"; }; N='{"nullValue":null}'
user="{\"fields\":{\"id\":$(S u1),\"name\":$(S haku),\"email\":$N,\"photoUrl\":$N,\"score\":$(I 5000),\"country\":$(S EC),\"countryCode\":$(S ec),\"city\":$N,\"password\":$N}}"
check "create user" allow POST "users?documentId=u1" "$user"
check "create user extra field" deny POST "users?documentId=u2" "{\"fields\":{\"name\":$(S x),\"score\":$(I 5000),\"admin\":{\"booleanValue\":true}}}"
check "create user huge score" deny POST "users?documentId=u3" "{\"fields\":{\"name\":$(S x),\"score\":$(I 999999)}}"
check "read user" allow GET "users/u1"
check "update score +150" allow PATCH "users/u1?updateMask.fieldPaths=score" "{\"fields\":{\"score\":$(I 5150)}}"
check "update score +50000" deny PATCH "users/u1?updateMask.fieldPaths=score" "{\"fields\":{\"score\":$(I 55150)}}"
check "rename user" deny PATCH "users/u1?updateMask.fieldPaths=name" "{\"fields\":{\"name\":$(S evil)}}"
check "update profile" allow PATCH "users/u1?updateMask.fieldPaths=photoUrl&updateMask.fieldPaths=city&updateMask.fieldPaths=password" "{\"fields\":{\"photoUrl\":$(S http://x),\"city\":$(S Quito),\"password\":$(S abc123hash)}}"
check "delete user" deny DELETE "users/u1"
match="{\"fields\":{\"id\":$(S m1),\"state\":$(S open),\"TILES\":{\"arrayValue\":{}},\"hostPlayerId\":$(S u1),\"invitedPlayerId\":$N}}"
check "create match" allow POST "matches?documentId=m1" "$match"
check "create match started" deny POST "matches?documentId=m2" "{\"fields\":{\"state\":$(S finished),\"TILES\":{\"arrayValue\":{}},\"hostPlayerId\":$(S u1)}}"
check "query open matches" allow GET "matches"
check "join match" allow PATCH "matches/m1?updateMask.fieldPaths=invitedPlayerId&updateMask.fieldPaths=state" "{\"fields\":{\"invitedPlayerId\":$(S u2),\"state\":$(S playing)}}"
check "add tiles" allow PATCH "matches/m1?updateMask.fieldPaths=TILES" "{\"fields\":{\"TILES\":{\"arrayValue\":{\"values\":[$(S 'a b c')]}}}}"
check "hijack host" deny PATCH "matches/m1?updateMask.fieldPaths=hostPlayerId" "{\"fields\":{\"hostPlayerId\":$(S evil)}}"
check "bad state" deny PATCH "matches/m1?updateMask.fieldPaths=state" "{\"fields\":{\"state\":$(S hacked)}}"
check "finish match" allow PATCH "matches/m1?updateMask.fieldPaths=state" "{\"fields\":{\"state\":$(S finished)}}"
check "delete match" deny DELETE "matches/m1"
check "add token" allow POST "tokens?documentId=t1" "{\"fields\":{\"token\":$(S abc)}}"
check "edit token" deny PATCH "tokens/t1?updateMask.fieldPaths=token" "{\"fields\":{\"token\":$(S zzz)}}"
check "read tokens" allow GET "tokens"
check "unknown collection write" deny POST "secrets?documentId=s1" "{\"fields\":{\"x\":$(S y)}}"
check "unknown collection read" deny GET "secrets/s1"
echo "passed $pass, failed $fail"
