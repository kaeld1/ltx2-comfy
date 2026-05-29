# LTX-2.3 worker for RunPod Serverless = official worker-comfyui + LTX custom nodes.
# Model weights are NOT baked in — they live on the attached RunPod network volume
# (mounted at /runpod-volume), so workers start without downloading ~70 GB.
ARG WORKER_COMFYUI_TAG=5.8.5-base
FROM runpod/worker-comfyui:${WORKER_COMFYUI_TAG}

WORKDIR /comfyui/custom_nodes
RUN git clone --depth 1 https://github.com/Lightricks/ComfyUI-LTXVideo.git && \
    git clone --depth 1 https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git && \
    git clone --depth 1 https://github.com/ClownsharkBatwing/RES4LYF.git

RUN for d in ComfyUI-LTXVideo ComfyUI-VideoHelperSuite RES4LYF; do \
      if [ -f "$d/requirements.txt" ]; then pip install --no-cache-dir -r "$d/requirements.txt" || true; fi; \
    done

COPY extra_model_paths.yaml /comfyui/extra_model_paths.yaml
WORKDIR /comfyui
