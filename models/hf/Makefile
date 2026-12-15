

include ../../make/env.mk


MODEL_HOME := ../flagship
MODEL_NAME := opus-big

HF_ORG     := Helsinki-NLP
HF_NAME    := marmot-16B-270M
# HF_NAME    := mammoth-G2A4-L6-L32L32-H4D1024


MODEL_DIR     := ${MODEL_HOME}/${MODEL_NAME}/mammoth
CONVERT_TO_HF := mammoth_export_hf
PUSH_TO_HF    := mammoth_upload



.PHONY: convert
convert: ${HF_NAME}

${HF_NAME}:
	${CONVERT_TO_HF} --modular \
		--checkpoint-dir ${MODEL_DIR} \
		--output-dir ${HF_NAME} \

.PHONY: push
push: ${HF_NAME}
	${PUSH_TO_HF} --model-dir $< --repo-id ${HF_ORG}/$<

