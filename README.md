# LTX-2.3 I2V + ID-LoRA (Low VRAM) — RunPod One-Click Deploy

ComfyUI Docker image for LTX-2.3 Image-to-Video with ID-LoRA, audio sampling, and two-stage latent upscaling.
Supports **two GPU paths** — fp8 for 24 GB cards or GGUF for 12-16 GB cards.
Uses your **existing RunPod persistent volume**.

## GPU Options

| Path | Model | VRAM | RunPod GPU | Cost |
|------|-------|------|------------|------|
| **fp8** (default) | distilled fp8 scaled | ~24 GB | RTX 4090, A5000 | $$ |
| **GGUF** (budget) | distilled Q5_K_M | ~12-16 GB | RTX 4000, A4000 | $ |

Both paths are installed — just swap the loader node in the workflow.

## Architecture

```
Docker Image (lightweight)               Persistent Volume (/workspace)
├── Base: runpod/comfyui                  └── runpod-slim/ComfyUI/models/
├── download_models.sh                        ├── diffusion_models/
└── wraps /original_start.sh                  │   ├── ltx-2.3-22b-distilled..._fp8_scaled.safetensors
                                              │   └── MelBandRoformer_fp16.safetensors
                                              ├── unet/
                                              │   └── ltx-2.3-22b-distilled-Q5_K_M.gguf
                                              ├── text_encoders/
                                              │   ├── gemma_3_12B_it_fp4_mixed.safetensors
                                              │   ├── gemma-3-12b-it-IQ4_XS.gguf
                                              │   └── ltx-2.3_text_projection_bf16.safetensors
                                              ├── loras/
                                              │   ├── ltx-2.3-22b-distilled-lora-384.safetensors
                                              │   └── ltx-2.3-id-lora-talkvid-3k.safetensors
                                              ├── vae/
                                              │   ├── LTX23_video_vae_bf16.safetensors
                                              │   └── LTX23_audio_vae_bf16.safetensors
                                              └── latent_upscale_models/
                                                  └── ltx-2.3-spatial-upscaler-x2-1.1.safetensors
```

## Quick Start

### 1. Build & Push Docker Image

**Option A — GitHub Actions (recommended):**
1. Create a new GitHub repo and push this folder
2. Add secrets: `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`
3. Push to `main` — image builds and pushes automatically

**Option B — Local build:**
```bash
docker build -t yourusername/ltx23-i2v:latest .
docker push yourusername/ltx23-i2v:latest
```

### 2. RunPod Template

| Setting              | Value                                   |
|----------------------|-----------------------------------------|
| Container Image      | `yourusername/ltx23-i2v:latest`         |
| Container Disk       | 20 GB                                   |
| Volume Mount Path    | `/workspace` (same existing volume!)    |
| HTTP Port            | `8188` (label: comfyui)                 |
| HTTP Port            | `8888` (label: jupyter)                 |
| TCP Port             | `22` (label: ssh)                       |
| Env: `HF_TOKEN`      | Your HuggingFace read token             |

### 3. Deploy

- **First launch:** Downloads ~35 GB of models (both fp8 + GGUF paths). Takes 10-20 min.
- **Every launch after:** Boots in ~30 seconds.

## Models Downloaded

### fp8 Path (~24 GB VRAM)
| Model | Size |
|-------|------|
| ltx-2.3-22b-distilled_transformer_only_fp8_scaled | ~14 GB |
| gemma_3_12B_it_fp4_mixed | 9.5 GB |

### GGUF Path (~12-16 GB VRAM)
| Model | Size |
|-------|------|
| ltx-2.3-22b-distilled-Q5_K_M.gguf | ~9 GB |
| gemma-3-12b-it-IQ4_XS.gguf | ~5 GB |

### Shared (both paths)
| Model | Size |
|-------|------|
| ltx-2.3_text_projection_bf16 | 1.16 GB |
| ltx-2.3-22b-distilled-lora-384 | 7.6 GB |
| ltx-2.3-id-lora-talkvid-3k | 1.16 GB |
| LTX23_video_vae_bf16 | 1.45 GB |
| LTX23_audio_vae_bf16 | 365 MB |
| ltx-2.3-spatial-upscaler-x2-1.1 | ~1 GB |
| MelBandRoformer_fp16 | 456 MB |

## Custom Nodes Installed at Runtime

- ComfyUI-KJNodes
- ComfyUI-VideoHelperSuite
- ComfyUI-MelBandRoFormer
- ComfyUI-GGUF
- ComfyMath
- ComfyUI-Manager

## HuggingFace Token

Get one at: https://huggingface.co/settings/tokens (needs **read** permission).

Accept the Gemma license: https://huggingface.co/google/gemma-3-12b-it
