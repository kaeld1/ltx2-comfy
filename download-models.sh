#!/usr/bin/env bash
#
# Populate the LTX-2.3 RunPod network volume ONCE, from a cheap temporary pod
# that has the volume attached. After this finishes you can delete the pod; the
# serverless endpoint mounts the same volume read-only-fast at /runpod-volume and
# never re-downloads these weights.
#
# Usage (on the temp pod, volume mounted at /workspace):
#   export HF_TOKEN=hf_xxx            # recommended: avoids gated/rate limits
#   VOLUME_ROOT=/workspace bash download-models.sh
#
# Idempotent: existing files are skipped, so it is safe to re-run after a drop.
# Keep this list in sync with server/services/comfyWorkflow/modelManifest.ts.

set -euo pipefail

VOLUME_ROOT="${VOLUME_ROOT:-/workspace}"
TMP="${VOLUME_ROOT}/.hf-tmp"
mkdir -p "$TMP"

if ! command -v hf >/dev/null 2>&1; then
  echo "Installing huggingface_hub CLI..."
  pip install -q "huggingface_hub[cli]"
fi

TOKEN_ARG=()
if [ -n "${HF_TOKEN:-}" ]; then TOKEN_ARG=(--token "$HF_TOKEN"); fi

fetch() {
  local repo="$1" repofile="$2" dest="$3"
  if [ -f "${VOLUME_ROOT}/${dest}" ]; then
    echo "✓ skip (exists): ${dest}"
    return
  fi
  echo "↓ ${repo} :: ${repofile}  ->  ${dest}"
  mkdir -p "$(dirname "${VOLUME_ROOT}/${dest}")"
  hf download "$repo" "$repofile" --local-dir "$TMP" "${TOKEN_ARG[@]}"
  mv "${TMP}/${repofile}" "${VOLUME_ROOT}/${dest}"
}

# --- Required core ---
fetch "Lightricks/LTX-2.3" "ltx-2.3-22b-dev.safetensors" "checkpoints/ltx-2.3-22b-dev.safetensors"
fetch "Comfy-Org/ltx-2" "split_files/text_encoders/gemma_3_12B_it_fp8_scaled.safetensors" "text_encoders/comfy_gemma_3_12B_it.safetensors"
fetch "Lightricks/LTX-2.3" "ltx-2.3-22b-distilled-lora-384-1.1.safetensors" "loras/ltxv/ltx2/ltx-2.3-22b-distilled-lora-384-1.1.safetensors"
fetch "Comfy-Org/ltx-2.3" "split_files/loras/ltx-2.3-id-lora-talkvid-3k.safetensors" "loras/ltx-2.3-id-lora-talkvid-3k.safetensors"

# --- Optional (identity alt + two-stage quality upscalers) ---
fetch "Comfy-Org/ltx-2.3" "split_files/loras/ltx-2.3-id-lora-celebvhq-3k.safetensors" "loras/ltx-2.3-id-lora-celebvhq-3k.safetensors"
fetch "Lightricks/LTX-2.3" "ltx-2.3-spatial-upscaler-x2-1.0.safetensors" "upscale_models/ltx-2.3-spatial-upscaler-x2-1.0.safetensors"
fetch "Lightricks/LTX-2.3" "ltx-2.3-temporal-upscaler-x2-1.0.safetensors" "upscale_models/ltx-2.3-temporal-upscaler-x2-1.0.safetensors"

rm -rf "$TMP"
echo ""
echo "Done. Volume layout under ${VOLUME_ROOT}:"
find "$VOLUME_ROOT" -maxdepth 3 -name "*.safetensors" -printf "  %p\n" 2>/dev/null || true
echo ""
echo "Next: create the serverless endpoint with this volume attached"
echo "  (scripts/runpod-ltx2/create-endpoint.ts)."
