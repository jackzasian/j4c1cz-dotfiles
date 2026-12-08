#!/usr/bin/env bash
# wallkit-setup-wallfx.sh — set up the BiRefNet cut-out venv for wallfx.
#
# ~1 GB in ~/.local/share/wallfx/venv (rembg + onnxruntime-openvino +
# opencv-python-headless + numpy + pillow); the birefnet-general-lite model
# (~210 MB) downloads into ~/.local/share/wallfx/models on first use.
# Without this venv wallfx degrades to contagion/fade transitions (no
# character outlines). Idempotent: re-run any time.
set -euo pipefail

VENV="$HOME/.local/share/wallfx/venv"
PACKAGES=(rembg onnxruntime-openvino opencv-python-headless numpy pillow)

command -v uv >/dev/null 2>&1 || { echo "wallkit: uv is required (not on PATH)" >&2; exit 1; }

if [ ! -x "$VENV/bin/python" ]; then
    echo "wallkit: creating venv at $VENV"
    uv venv --python 3.12 "$VENV"
fi

echo "wallkit: installing ${PACKAGES[*]}"
uv pip install --python "$VENV/bin/python" "${PACKAGES[@]}"

# Import smoke test: the three imports wallfx actually needs at runtime.
"$VENV/bin/python" - <<'PY'
import rembg, cv2, numpy  # noqa: F401
print("wallkit: wallfx venv OK (rembg, opencv, numpy import)")
PY

echo "wallkit: done. The BiRefNet model downloads on the first cut-out (~210 MB)."
