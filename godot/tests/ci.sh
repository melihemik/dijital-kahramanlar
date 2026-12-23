#!/bin/bash
# Bütün denetimleri yan yana çalıştırır; biri bile başarısız olursa hata koduyla biter.
cd "$(dirname "$0")/.." || exit 1
logs=$(mktemp -d)
names=(); pids=()
start() { local name=$1; shift; "$@" > "$logs/$name" 2>&1 & names+=("$name"); pids+=($!); }
smoke() { local name=$1; shift; start "$name" timeout 1200 godot --headless --path . --fixed-fps 30 -s res://tests/smoke.gd -- quality=low "$@"; }

start icerik timeout 300 godot --headless --path . -s res://tests/content.gd
smoke akis part=flow
smoke oyunlar1 games=balloon,doctor,maze,secret
smoke oyunlar2 games=worm,door,tower,match,trap
smoke oyunlar3 games=bridge,photo,dance,cup,puzzle

failed=0
for i in "${!pids[@]}"; do
	if wait "${pids[$i]}"; then
		echo "TAMAM ${names[$i]}: $(grep -v '^$' "$logs/${names[$i]}" | grep -iE 'duman|sorun|denetim' | tail -1)"
	else
		failed=1
		echo "::error::${names[$i]} denetimi başarısız"
		tail -40 "$logs/${names[$i]}"
	fi
done
exit $failed
