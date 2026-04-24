FROM runpod/comfyui:latest

# ─── Copy download/setup script & workflow to temp locations ─────────
# (ComfyUI dir doesn't exist at build time — base image creates it)
COPY start.sh /download_models.sh
RUN chmod +x /download_models.sh

COPY Workflow-1.json /tmp/ltx23_i2v_workflow.json

# ─── Wrap the base image's entrypoint ───────────────────────────────
# Download models + install nodes first, then run original startup
RUN mv /start.sh /original_start.sh 2>/dev/null; \
    printf '#!/bin/bash\n/download_models.sh\nexec /original_start.sh "$@"\n' > /start.sh && \
    chmod +x /start.sh
