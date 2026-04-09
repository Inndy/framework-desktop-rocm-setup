#!/bin/bash

export HSA_OVERRIDE_GFX_VERSION=11.5.1
export GGML_CUDA_ENABLE_UNIFIED_MEMORY=1

IS_SYSTEMD_SERVICE=
PARALLEL=1

while [[ $# -gt 0 ]]; do
	case "$1" in
		--service)
			IS_SYSTEMD_SERVICE=1
			shift
			;;
		-p|--parallel)
			PARALLEL="$2"
			shift 2
			;;
		-*)
			echo "Error: Unknown option $1" >&2
			exit 1
			;;
	esac
done

if [ -n "$IS_SYSTEMD_SERVICE" ]
then
	# delay start service
	sleep 1
fi

#context_size=$((128*1024*$PARALLEL))

# load context size from model
context_size=0
local_llama_server="$(dirname "$0")"/build/bin/llama-server
llama_server="${llama_server:-"$local_llama_server"}"

# server display name
model_name="openai/gpt-oss-120b"
hf_model=ggml-org/gpt-oss-120b-GGUF

exec "$llama_server" -hf "$hf_model" \
	--flash-attn on --prio 3 -cram -1 --n-gpu-layers all \
	--host 0.0.0.0 --port 1234 --metrics \
	--verbosity 3 --mlock \
	-a "$model_name" \
	--ctx-size "$context_size" \
	--batch-size 4096 --ubatch-size 4096 --parallel "$PARALLEL" \
	--reasoning auto \
	"$@"
