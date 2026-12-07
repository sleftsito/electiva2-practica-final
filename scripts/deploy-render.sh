#!/usr/bin/env bash
set -euo pipefail

: "${RENDER_API_KEY:?Configure the RENDER_API_KEY repository secret.}"
: "${RENDER_OWNER_ID:?Configure RENDER_OWNER_ID as a repository variable or secret.}"
: "${IMAGE_REF:?Set IMAGE_REF to the published Docker image.}"

API=https://api.render.com/v1
SERVICE_NAME=electiva2-practica-final

api() {
  curl --fail-with-body --silent --show-error --max-time 60 \
    -H "Authorization: Bearer $RENDER_API_KEY" \
    -H "Accept: application/json" \
    -H "Content-Type: application/json" "$@"
}

services=$(api --get "$API/services" --data-urlencode "ownerId=$RENDER_OWNER_ID" \
  --data-urlencode "name=$SERVICE_NAME" --data-urlencode "includePreviews=false" --data-urlencode "limit=100")
matches=$(jq --arg name "$SERVICE_NAME" '[.[] | .service | select(.name == $name)]' <<< "$services")
count=$(jq 'length' <<< "$matches")
if [[ "$count" == 0 ]]; then
  echo "Creating free Render web service from Docker Hub."
  payload=$(jq -n --arg owner "$RENDER_OWNER_ID" --arg name "$SERVICE_NAME" --arg image "$IMAGE_REF" \
    '{type:"web_service",name:$name,ownerId:$owner,autoDeployTrigger:"off",image:{ownerId:$owner,imagePath:$image},serviceDetails:{runtime:"image",plan:"free",region:"virginia",healthCheckPath:"/health"}}')
  result=$(api -X POST "$API/services" -d "$payload")
  service_id=$(jq -er '.service.id' <<< "$result")
  deploy_id=$(jq -er '.deployId' <<< "$result")
elif [[ "$count" == 1 ]]; then
  service_id=$(jq -er '.[0].id' <<< "$matches")
  existing_image=$(jq -er '.[0].imagePath' <<< "$matches")
  # Prevent deploying to an unrelated service with the same name.
  case "$existing_image" in
    docker.io/slefsito/electiva2-practica-final:*|docker.io/slefsito/electiva2-practica-final@*|slefsito/electiva2-practica-final:*|slefsito/electiva2-practica-final@*) ;;
    *) echo "Existing service has an unexpected image. Refusing to deploy."; exit 1 ;;
  esac
  payload=$(jq -n --arg image "$IMAGE_REF" '{imageUrl:$image}')
  result=$(api -X POST "$API/services/$service_id/deploys" -d "$payload")
  deploy_id=$(jq -er '.id' <<< "$result")
else
  echo "Multiple matching services. Refusing to deploy."; exit 1
fi

echo "Render service: $service_id; deploy: $deploy_id"
for attempt in $(seq 1 90); do
  deploy=$(api "$API/services/$service_id/deploys/$deploy_id")
  status=$(jq -er '.status' <<< "$deploy")
  echo "Deployment status: $status"
  case "$status" in
    live)
      service=$(api "$API/services/$service_id")
      url=$(jq -er '.serviceDetails.url' <<< "$service")
      curl --fail --silent --show-error --retry 5 --retry-all-errors --max-time 60 "${url%/}/?utm_source=chatgpt.com" | grep -F '¡Hola, mundo!'
      curl --fail --silent --show-error --retry 5 --retry-all-errors --max-time 60 "${url%/}/health" | jq -e '.status == "ok"'
      echo "Production URL: $url"
      if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
        printf '### Production deployment\n\n- URL: %s\n- Image: %s\n- Deploy: %s\n' "$url" "$IMAGE_REF" "$deploy_id" >> "$GITHUB_STEP_SUMMARY"
      fi
      exit 0 ;;
    build_failed|update_failed|pre_deploy_failed|canceled|deactivated) exit 1 ;;
  esac
  sleep 10
done
echo "Timed out waiting for Render deployment."
exit 1
