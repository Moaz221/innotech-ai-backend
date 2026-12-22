#!/usr/bin/env bash
# Tests the deployed functions and wires PREDICT_URL on the chat function.
set -uo pipefail
REGION=eu-north-1
ids=$(aws apigatewayv2 get-apis --region "$REGION" --output text --query "Items[].[Name,ApiId]")
XID=$(echo "$ids" | awk '$1=="stellaris-xray-api"{print $2}')
CID=$(echo "$ids" | awk '$1=="stellaris-chat-api"{print $2}')
XURL="https://$XID.execute-api.$REGION.amazonaws.com"
CHATURL="https://$CID.execute-api.$REGION.amazonaws.com"
echo "XRAY_URL=$XURL"
echo "CHAT_URL=$CHATURL"
echo "--- chat health"
curl -s -m 150 "$CHATURL/health"; echo
echo "--- xray health"
curl -s -m 150 "$XURL/health"; echo
echo "--- point the chat backend at the xray service"
aws lambda update-function-configuration --function-name stellaris-chat --region "$REGION" \
  --environment "Variables={PREDICT_URL=$XURL}" --output text --query LastUpdateStatus
echo "--- download a real chest X-ray from Drive"
curl -sL "https://drive.usercontent.google.com/download?id=1HZqL3yYXsUPE71WWH-FDwCIUTX-5tExr&export=download&confirm=t" -o /tmp/x.png
ls -l /tmp/x.png
echo "--- predict"
curl -s -m 200 -F "file=@/tmp/x.png" "$XURL/predict" -o /tmp/pred.json -w "http=%{http_code}\n"
python3 - <<'PY'
import json
try:
    d=json.load(open('/tmp/pred.json'))
except Exception as e:
    print('bad json:', open('/tmp/pred.json','rb').read()[:300]); raise SystemExit
out={k:(('len=%d'%len(v)) if isinstance(v,str) and len(v)>60 else v) for k,v in d.items()}
print(json.dumps(out)[:900])
PY
echo TEST_DONE
