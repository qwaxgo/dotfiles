#!/bin/bash
# タイムアウトを5秒に設定し、レスポンスが遅い場合は諦める
# フォーマット: %l(場所), %t(気温), %c(天候アイコン)
DATA=$(curl -s --max-time 5 "https://wttr.in/?format=%l:+%t+%c")
if [ $? -eq 0 ]; then
    echo "$DATA" > /tmp/weather_cache
else
    # 失敗時はキャッシュを更新しないか、エラーを書き込む
    echo "Weather Unavailable" > /tmp/weather_cache
fi
