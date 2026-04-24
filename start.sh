#!/bin/bash
set -e

# ─── Configuration ───────────────────────────────────────────────────
COMFYUI_PATH=/workspace/runpod-slim/ComfyUI
MODELS_PATH=${COMFYUI_PATH}/models
CUSTOM_NODES_PATH=${COMFYUI_PATH}/custom_nodes

echo "============================================"
echo "  LTX-2.3 I2V + ID-LoRA (Low VRAM)"
echo "  RunPod Startup"
echo "============================================"

# ─── Wait for base image to finish ComfyUI setup ────────────────────
for i in $(seq 1 30); do
    if [ -f ${COMFYUI_PATH}/main.py ]; then
        break
    fi
    echo "Waiting for ComfyUI setup... ($i/30)"
    sleep 2
done

# ─── Create model directories ───────────────────────────────────────
mkdir -p \
    ${MODELS_PATH}/diffusion_models \
    ${MODELS_PATH}/unet \
    ${MODELS_PATH}/loras \
    ${MODELS_PATH}/vae \
    ${MODELS_PATH}/text_encoders \
    ${MODELS_PATH}/latent_upscale_models

# ─── Download helper ─────────────────────────────────────────────────
download_if_missing() {
    local dest="$1"
    local url="$2"
    local filename=$(basename "$dest")

    if [ -f "$dest" ]; then
        echo "✓ ${filename} already exists, skipping."
    else
        echo "⬇ Downloading ${filename}..."
        curl -L \
            -H "Authorization: Bearer ${HF_TOKEN}" \
            --retry 5 \
            --retry-delay 10 \
            --progress-bar \
            -o "${dest}.tmp" \
            "$url"
        mv "${dest}.tmp" "$dest"
        echo "✓ ${filename} downloaded."
    fi
}

# ═══════════════════════════════════════════════════════════════════════
# PATH A: Standard fp8 (needs ~24 GB VRAM)
# ═══════════════════════════════════════════════════════════════════════

# Distilled transformer-only fp8 (~14 GB)
download_if_missing \
    "${MODELS_PATH}/diffusion_models/ltx-2.3-22b-distilled_transformer_only_fp8_scaled.safetensors" \
    "https://huggingface.co/Kijai/LTX2.3_comfy/resolve/main/diffusion_models/ltx-2.3-22b-distilled_transformer_only_fp8_scaled.safetensors"

# Text encoder — Gemma fp4 mixed (9.5 GB)
download_if_missing \
    "${MODELS_PATH}/text_encoders/gemma_3_12B_it_fp4_mixed.safetensors" \
    "https://huggingface.co/Comfy-Org/ltx-2/resolve/main/split_files/text_encoders/gemma_3_12B_it_fp4_mixed.safetensors"

# Text projection (1.16 GB)
download_if_missing \
    "${MODELS_PATH}/text_encoders/ltx-2.3_text_projection_bf16.safetensors" \
    "https://huggingface.co/Kijai/LTX2.3_comfy/resolve/main/text_encoders/ltx-2.3_text_projection_bf16.safetensors"

# ═══════════════════════════════════════════════════════════════════════
# PATH B: GGUF (needs ~12-16 GB VRAM) — optional, for low VRAM GPUs
# ═══════════════════════════════════════════════════════════════════════

# Distilled GGUF Q5_K_M (~9 GB)
download_if_missing \
    "${MODELS_PATH}/unet/ltx-2.3-22b-distilled-Q5_K_M.gguf" \
    "https://huggingface.co/unsloth/LTX-2.3-GGUF/resolve/main/distilled/ltx-2.3-22b-distilled-Q5_K_M.gguf"

# Gemma GGUF IQ4_XS (~5 GB)
download_if_missing \
    "${MODELS_PATH}/text_encoders/gemma-3-12b-it-IQ4_XS.gguf" \
    "https://huggingface.co/unsloth/gemma-3-12b-it-GGUF/resolve/main/gemma-3-12b-it-IQ4_XS.gguf"

# ═══════════════════════════════════════════════════════════════════════
# SHARED MODELS (both paths need these)
# ═══════════════════════════════════════════════════════════════════════

# Distilled LoRA (7.6 GB)
# Check if it already exists from old setup
if [ ! -f "${MODELS_PATH}/loras/ltx-2.3-22b-distilled-lora-384.safetensors" ]; then
    download_if_missing \
        "${MODELS_PATH}/loras/ltx-2.3-22b-distilled-lora-384.safetensors" \
        "https://huggingface.co/Lightricks/LTX-2.3/resolve/main/ltx-2.3-22b-distilled-lora-384.safetensors"
else
    echo "✓ ltx-2.3-22b-distilled-lora-384.safetensors already exists, skipping."
fi

# ID-LoRA TalkVid-3K (1.16 GB)
download_if_missing \
    "${MODELS_PATH}/loras/ltx-2.3-id-lora-talkvid-3k.safetensors" \
    "https://huggingface.co/Comfy-Org/ltx-2.3/resolve/main/split_files/loras/ltx-2.3-id-lora-talkvid-3k.safetensors"

# Video VAE (1.45 GB)
download_if_missing \
    "${MODELS_PATH}/vae/LTX23_video_vae_bf16.safetensors" \
    "https://huggingface.co/Kijai/LTX2.3_comfy/resolve/main/vae/LTX23_video_vae_bf16.safetensors"

# Audio VAE (365 MB)
download_if_missing \
    "${MODELS_PATH}/vae/LTX23_audio_vae_bf16.safetensors" \
    "https://huggingface.co/Kijai/LTX2.3_comfy/resolve/main/vae/LTX23_audio_vae_bf16.safetensors"

# Latent upscaler x2 v1.1 (~1 GB)
download_if_missing \
    "${MODELS_PATH}/latent_upscale_models/ltx-2.3-spatial-upscaler-x2-1.1.safetensors" \
    "https://huggingface.co/Lightricks/LTX-2.3/resolve/main/ltx-2.3-spatial-upscaler-x2-1.1.safetensors"

# MelBandRoformer fp16 (456 MB)
download_if_missing \
    "${MODELS_PATH}/diffusion_models/MelBandRoformer_fp16.safetensors" \
    "https://huggingface.co/Kijai/MelBandRoFormer_comfy/resolve/main/MelBandRoformer_fp16.safetensors"

echo ""
echo "✅ All models ready!"
echo ""

# ─── Install custom nodes (if not already present) ───────────────────
echo "📦 Checking custom nodes..."

install_node() {
    local name="$1"
    local url="$2"
    if [ ! -d "${CUSTOM_NODES_PATH}/${name}" ]; then
        echo "  Installing ${name}..."
        git clone "$url" ${CUSTOM_NODES_PATH}/${name}
        if [ -f "${CUSTOM_NODES_PATH}/${name}/requirements.txt" ]; then
            pip install -r ${CUSTOM_NODES_PATH}/${name}/requirements.txt || true
        fi
    else
        echo "  ✓ ${name} already installed."
    fi
}

# KJNodes (ImageResizeKJv2, VAELoaderKJ, SimpleCalculatorKJ, GetImageSizeAndCount)
install_node "ComfyUI-KJNodes" \
    "https://github.com/kijai/ComfyUI-KJNodes.git"

# VideoHelperSuite (VHS_VideoCombine)
install_node "ComfyUI-VideoHelperSuite" \
    "https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git"

# MelBandRoFormer (audio separation)
install_node "ComfyUI-MelBandRoFormer" \
    "https://github.com/kijai/ComfyUI-MelBandRoFormer.git"

# GGUF support (DualCLIPLoaderGGUF, UnetLoaderGGUF)
install_node "ComfyUI-GGUF" \
    "https://github.com/city96/ComfyUI-GGUF.git"

# ComfyMath (ComfyMathExpression)
install_node "ComfyMath" \
    "https://github.com/evanspearman/ComfyMath.git"

# ComfyUI Manager
install_node "ComfyUI-Manager" \
    "https://github.com/Comfy-Org/ComfyUI-Manager.git"

# ─── Symlink MelBandRoformer model into its custom node ──────────────
MELBAND_NODE_DIR=${CUSTOM_NODES_PATH}/ComfyUI-MelBandRoFormer/models
if [ -d "${CUSTOM_NODES_PATH}/ComfyUI-MelBandRoFormer" ]; then
    mkdir -p ${MELBAND_NODE_DIR}
    ln -sf ${MODELS_PATH}/diffusion_models/MelBandRoformer_fp16.safetensors \
           ${MELBAND_NODE_DIR}/MelBandRoformer_fp16.safetensors
fi

# ─── Copy workflow ───────────────────────────────────────────────────
mkdir -p ${COMFYUI_PATH}/user/default/workflows
cp -n /tmp/ltx23_i2v_workflow.json \
      ${COMFYUI_PATH}/user/default/workflows/ltx23_i2v_workflow.json 2>/dev/null || true

# ─── Manager security level ─────────────────────────────────────────
mkdir -p ${COMFYUI_PATH}/user/__manager
printf '[manager]\nsecurity_level = weak\n' > ${COMFYUI_PATH}/user/__manager/config.ini

echo ""
echo "✅ Custom nodes ready!"
echo "🚀 Handing off to ComfyUI..."
echo ""
