NESTOR ?= $(NESTOR_DOCKER_COMPOSE) exec -e OLLAMA_HOST=ai-nestor:11434 nestor

NESTOR_OLLAMA ?= $(NESTOR) ollama

NESTOR_OLLAMA_MODEL_SIZES ?= \
 7b \
 8b \
 12b \
 14b \
 16b \
 30b-a3b \
 30b \
 35b-a3b

nestor-pull-ollama-models: $(NESTOR_OLLAMA_MODEL_SIZES:%=nestor-pull-ollama-%-models)
	@echo "🧩 All models pulled successfully."
.PHONY: nestor-pull-ollama-models

nestor-ollama-server: nestor-ollama-server-up nestor-ollama-pull-models
	@echo "🚀 Ollama server is running and models are pulled."
.PHONY: nestor-ollama-server

nestor-ollama-server-up: nestor-ollama
	@echo "Starting ollama server..."
	$(NESTOR_OLLAMA) serve
.PHONY: nestor-ollama-server-up

NESTOR_LLMFIT ?= $(NESTOR) llmfit

nestor-llmfit-recommend:
	@echo "Running llmfit recommend..."
	@$(NESTOR_LLMFIT) recommend \
		--use-case coding \
		--json
.PHONY: nestor-llmfit-recommend

NESTOR_OLLAMA_7B_MODELS ?= \
 qwen2.5-coder:7b

$(NESTOR_OLLAMA_7B_MODELS:%:7b=nestor-pull-ollama-7b-%-model):
	@echo "Pulling model $(@:nestor-pull-ollama-7b-%-model=%) with ollama..."
	$(NESTOR_OLLAMA) pull $(@:nestor-pull-ollama-7b-%-model=%):7b
.PHONY: $(NESTOR_OLLAMA_7B_MODELS:%:7b=nestor-pull-ollama-7b-%-model)

nestor-pull-ollama-7b-models: $(NESTOR_OLLAMA_7B_MODELS:%:7b=nestor-pull-ollama-7b-%-model)
	@echo "All 7b models pulled successfully."
.PHONY: nestor-pull-ollama-7b-models

NESTOR_OLLAMA_8B_MODELS ?= \
 qwen3:8b \
 llama3.1:8b

$(NESTOR_OLLAMA_8B_MODELS:%:8b=nestor-pull-ollama-8b-%-model):
	@echo "Pulling model $(@:nestor-pull-ollama-8b-%-model=%) with ollama..."
	$(NESTOR_OLLAMA) pull $(@:nestor-pull-ollama-8b-%-model=%):8b
.PHONY: $(NESTOR_OLLAMA_8B_MODELS:%:8b=nestor-pull-ollama-8b-%-model)

nestor-pull-ollama-8b-models: $(NESTOR_OLLAMA_8B_MODELS:%:8b=nestor-pull-ollama-8b-%-model)
	@echo "All 8b models pulled successfully."
.PHONY: nestor-pull-ollama-8b-models

NESTOR_OLLAMA_12B_MODELS ?= \
 gemma4:12b

$(NESTOR_OLLAMA_12B_MODELS:%:12b=nestor-pull-ollama-12b-%-model):
	@echo "Pulling model $(@:nestor-pull-ollama-12b-%-model=%) with ollama..."
	$(NESTOR_OLLAMA) pull $(@:nestor-pull-ollama-12b-%-model=%):12b
.PHONY: $(NESTOR_OLLAMA_12B_MODELS:%:12b=nestor-pull-ollama-12b-%-model)

nestor-pull-ollama-12b-models: $(NESTOR_OLLAMA_12B_MODELS:%:12b=nestor-pull-ollama-12b-%-model)
	@echo "All 12b models pulled successfully."
.PHONY: nestor-pull-ollama-12b-models

NESTOR_OLLAMA_14B_MODELS ?= \
 qwen2.5-coder:14b

$(NESTOR_OLLAMA_14B_MODELS:%:14b=nestor-pull-ollama-14b-%-model):
	@echo "Pulling model $(@:nestor-pull-ollama-14b-%-model=%) with ollama..."
	$(NESTOR_OLLAMA) pull $(@:nestor-pull-ollama-14b-%-model=%):14b
.PHONY: $(NESTOR_OLLAMA_14B_MODELS:%:14b=nestor-pull-ollama-14b-%-model)

nestor-pull-ollama-14b-models: $(NESTOR_OLLAMA_14B_MODELS:%:14b=nestor-pull-ollama-14b-%-model)
	@echo "All 14b models pulled successfully."
.PHONY: nestor-pull-ollama-14b-models

NESTOR_OLLAMA_16B_MODELS ?= \
 deepseek-coder-v2:16b \
 MFDoom/deepseek-coder-v2-tool-calling:16b
 
$(NESTOR_OLLAMA_16B_MODELS:%:16b=nestor-pull-ollama-16b-%-model):
	@echo "Pulling model $(@:nestor-pull-ollama-16b-%-model=%) with ollama..."
	$(NESTOR_OLLAMA) pull $(@:nestor-pull-ollama-16b-%-model=%):16b
.PHONY: $(NESTOR_OLLAMA_16B_MODELS:%:16b=nestor-pull-ollama-16b-%-model)

nestor-pull-ollama-16b-models: $(NESTOR_OLLAMA_16B_MODELS:%:16b=nestor-pull-ollama-16b-%-model)
	@echo "All 16b models pulled successfully."
.PHONY: nestor-pull-ollama-16b-models

NESTOR_OLLAMA_30B_A3B_MODELS ?= \
 qwen3:30b-a3b

$(NESTOR_OLLAMA_30B_A3B_MODELS:%:30b-a3b=nestor-pull-ollama-30b-a3b-%-model):
	@echo "Pulling model $(@:nestor-pull-ollama-30b-a3b-%-model=%) with ollama..."
	$(NESTOR_OLLAMA) pull $(@:nestor-pull-ollama-30b-a3b-%-model=%):30b-a3b
.PHONY: $(NESTOR_OLLAMA_30B_A3B_MODELS:%:30b-a3b=nestor-pull-ollama-30b-a3b-%-model)

nestor-pull-ollama-30b-a3b-models: $(NESTOR_OLLAMA_30B_A3B_MODELS:%:30b-a3b=nestor-pull-ollama-30b-a3b-%-model)
	@echo "All 30b-a3b models pulled successfully."
.PHONY: nestor-pull-ollama-30b-a3b-models

NESTOR_OLLAMA_30B_MODELS ?= \
 qwen3-coder:30b

$(NESTOR_OLLAMA_30B_MODELS:%:30b=nestor-pull-ollama-30b-%-model):
	@echo "Pulling model $(@:nestor-pull-ollama-30b-%-model=%) with ollama..."
	$(NESTOR_OLLAMA) pull $(@:nestor-pull-ollama-30b-%-model=%):30b
.PHONY: $(NESTOR_OLLAMA_30B_MODELS:%:30b=nestor-pull-ollama-30b-%-model)

nestor-pull-ollama-30b-models: $(NESTOR_OLLAMA_30B_MODELS:%:30b=nestor-pull-ollama-30b-%-model)
	@echo "All 30b models pulled successfully."
.PHONY: nestor-pull-ollama-30b-models

NESTOR_OLLAMA_35B_A3B_MODELS ?= \
 qwen4:35b-a3b

$(NESTOR_OLLAMA_35B_A3B_MODELS:%:35b-a3b=nestor-pull-ollama-35b-a3b-%-model):
	@echo "Pulling model $(@:nestor-pull-ollama-35b-a3b-%-model=%) with ollama..."
	$(NESTOR_OLLAMA) pull $(@:nestor-pull-ollama-35b-a3b-%-model=%):35b-a3b
.PHONY: $(NESTOR_OLLAMA_35B_A3B_MODELS:%:35b-a3b=nestor-pull-ollama-35b-a3b-%-model)

nestor-pull-ollama-35b-a3b-models: $(NESTOR_OLLAMA_35B_A3B_MODELS:%:35b-a3b=nestor-pull-ollama-35b-a3b-%-model)
	@echo "All 35b-a3b models pulled successfully."
.PHONY: nestor-pull-ollama-35b-a3b-models

VEGITO_LAB_OLLAMA ?= http://ollama.vegito.lab:11434

nestor-hermes-deepseek-create:
	@OLLAMA_HOST=$(VEGITO_LAB_OLLAMA) ollama create hermes-deepseek-coder-v2:16b -f Modelfile.hermes-deepseek
.PHONY: nestor-hermes-deepseek-create

nestor-hermes-deepseek-32K-create:
	@OLLAMA_HOST=$(VEGITO_LAB_OLLAMA) ollama create hermes-deepseek-32K-coder-v2:16b -f Modelfile.hermes-deepseek-32K
.PHONY: nestor-hermes-deepseek-32K-create

nestor-hermes-qwen-create:
	@OLLAMA_HOST=$(VEGITO_LAB_OLLAMA) ollama create hermes-qwen-coder-128k -f Modelfile.hermes-qwen
.PHONY: nestor-hermes-qwen-create