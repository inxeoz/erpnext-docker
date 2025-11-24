#!/usr/bin/env bash

# Frappe/ERPNext deployment script
# Usage: ./deploy.sh <apps_json_file> <frontend_port>
# Example: ./deploy.sh apps_mahakaal.json 8890

# Check if correct number of arguments provided
if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <apps_json_file> <frontend_port>"
  echo ""
  echo "Examples:"
  echo "  $0 apps_mahakaal.json 8890"
  echo "  $0 apps_mapit.json 8881"
  echo "  $0 /path/to/custom_apps.json 9000"
  exit 1
fi

APPS_JSON_FILE="$1"
FRONTEND_PORT="$2"

# Check if JSON file exists
if [ ! -f "$APPS_JSON_FILE" ]; then
  echo "Error: JSON file '$APPS_JSON_FILE' not found!"
  exit 1
fi

# Validate port number
if ! [[ "$FRONTEND_PORT" =~ ^[0-9]+$ ]] || [ "$FRONTEND_PORT" -lt 1 ] || [ "$FRONTEND_PORT" -gt 65535 ]; then
  echo "Error: Invalid port number '$FRONTEND_PORT'. Must be between 1 and 65535."
  exit 1
fi

# Extract app names from JSON file
# This parses the URLs and extracts the repository name (app name)
APPS_TO_INSTALL=$(jq -r '.[].url' "$APPS_JSON_FILE" | sed -E 's|.*/([^/]+)$|\1|' | sed 's/\.git$//' | tr '\n' ' ' | sed 's/ $//')

# Check if jq parsing was successful
if [ -z "$APPS_TO_INSTALL" ]; then
  echo "Error: Failed to extract apps from JSON file. Please check the file format."
  exit 1
fi

# Clean up previous deployment
docker compose -f combined.yml down --volumes

# Export environment variables
export FRONTEND_PORT
export APPS_TO_INSTALL
export APPS_JSON_BASE64=$(base64 -w 0 "$APPS_JSON_FILE")

echo -e "\n############# CONFIGURATION ################"
echo "Apps JSON File: $APPS_JSON_FILE"
echo "Frontend Port: $FRONTEND_PORT"
echo "Apps to Install: $APPS_TO_INSTALL"
echo -e "\n############# APPS_JSON_BASE64 ################"
echo "$APPS_JSON_BASE64"
echo -e "############# APPS_JSON_BASE64 ################\n"

# Build and deploy
docker compose -f combined.yml build
docker compose -f combined.yml up -d

echo -e "\n✓ Deployment complete!"
echo "Visit this URL:"
echo "http://localhost:$FRONTEND_PORT/"
