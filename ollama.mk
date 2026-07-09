VEGITO_AI_NESTOR ?= $(VEGITO_AI_NESTOR_DOCKER_COMPOSE) exec nestor

VEGITO_AI_NESTOR_OLLAMA ?= $(VEGITO_AI_NESTOR) ollama

VEGITO_AI_NESTOR_OLLAMA_MODEL_SIZES ?= \
 7b \
 8b \
 12b \
 14b \
 16b \
 30b-a3b

vegito-ai-nestor-pull-ollama-models: $(VEGITO_AI_NESTOR_OLLAMA_MODEL_SIZES:%=vegito-ai-nestor-pull-ollama-%-models)
	@echo "🧩 All models pulled successfully."
.PHONY: vegito-ai-nestor-pull-ollama-models

vegito-ai-nestor-ollama-server: vegito-ai-nestor-ollama-server-up vegito-ai-nestor-ollama-pull-models
	@echo "🚀 Ollama server is running and models are pulled."
.PHONY: vegito-ai-nestor-ollama-server

vegito-ai-nestor-ollama-server-up: vegito-ai-nestor-ollama
	@echo "Starting ollama server..."
	$(VEGITO_AI_NESTOR_OLLAMA) serve
.PHONY: vegito-ai-nestor-ollama-server-up

VEGITO_AI_NESTOR_LLMFIT ?= $(VEGITO_AI_NESTOR) llmfit

vegito-ai-nestor-llmfit-recommend:
	@echo "Running llmfit recommend..."
	@$(VEGITO_AI_NESTOR_LLMFIT) recommend \
		--use-case coding \
		--json
.PHONY: vegito-ai-nestor-llmfit-recommend

VEGITO_AI_NESTOR_OLLAMA_7B_MODELS ?= \
 qwen2.5-coder:7b

$(VEGITO_AI_NESTOR_OLLAMA_7B_MODELS:%:7b=vegito-ai-nestor-pull-ollama-7b-%-model):
	@echo "Pulling model $(@:vegito-ai-nestor-pull-ollama-7b-%-model=%) with ollama..."
	$(VEGITO_AI_NESTOR_OLLAMA) pull $(@:vegito-ai-nestor-pull-ollama-7b-%-model=%):7b
.PHONY: $(VEGITO_AI_NESTOR_OLLAMA_7B_MODELS:%:7b=vegito-ai-nestor-pull-ollama-7b-%-model)

vegito-ai-nestor-pull-ollama-7b-models: $(VEGITO_AI_NESTOR_OLLAMA_7B_MODELS:%:7b=vegito-ai-nestor-pull-ollama-7b-%-model)
	@echo "All 7b models pulled successfully."
.PHONY: vegito-ai-nestor-pull-ollama-7b-models

VEGITO_AI_NESTOR_OLLAMA_8B_MODELS ?= \
 qwen3:8b \
 llama3.1:8b

$(VEGITO_AI_NESTOR_OLLAMA_8B_MODELS:%:8b=vegito-ai-nestor-pull-ollama-8b-%-model):
	@echo "Pulling model $(@:vegito-ai-nestor-pull-ollama-8b-%-model=%) with ollama..."
	$(VEGITO_AI_NESTOR_OLLAMA) pull $(@:vegito-ai-nestor-pull-ollama-8b-%-model=%):8b
.PHONY: $(VEGITO_AI_NESTOR_OLLAMA_8B_MODELS:%:8b=vegito-ai-nestor-pull-ollama-8b-%-model)

vegito-ai-nestor-pull-ollama-8b-models: $(VEGITO_AI_NESTOR_OLLAMA_8B_MODELS:%:8b=vegito-ai-nestor-pull-ollama-8b-%-model)
	@echo "All 8b models pulled successfully."
.PHONY: vegito-ai-nestor-pull-ollama-8b-models

VEGITO_AI_NESTOR_OLLAMA_12B_MODELS ?= \
 gemma4:12b

$(VEGITO_AI_NESTOR_OLLAMA_12B_MODELS:%:12b=vegito-ai-nestor-pull-ollama-12b-%-model):
	@echo "Pulling model $(@:vegito-ai-nestor-pull-ollama-12b-%-model=%) with ollama..."
	$(VEGITO_AI_NESTOR_OLLAMA) pull $(@:vegito-ai-nestor-pull-ollama-12b-%-model=%):12b
.PHONY: $(VEGITO_AI_NESTOR_OLLAMA_12B_MODELS:%:12b=vegito-ai-nestor-pull-ollama-12b-%-model)

vegito-ai-nestor-pull-ollama-12b-models: $(VEGITO_AI_NESTOR_OLLAMA_12B_MODELS:%:12b=vegito-ai-nestor-pull-ollama-12b-%-model)
	@echo "All 12b models pulled successfully."
.PHONY: vegito-ai-nestor-pull-ollama-12b-models

VEGITO_AI_NESTOR_OLLAMA_14B_MODELS ?= \
 qwen2.5-coder:14b

$(VEGITO_AI_NESTOR_OLLAMA_14B_MODELS:%:14b=vegito-ai-nestor-pull-ollama-14b-%-model):
	@echo "Pulling model $(@:vegito-ai-nestor-pull-ollama-14b-%-model=%) with ollama..."
	$(VEGITO_AI_NESTOR_OLLAMA) pull $(@:vegito-ai-nestor-pull-ollama-14b-%-model=%):14b
.PHONY: $(VEGITO_AI_NESTOR_OLLAMA_14B_MODELS:%:14b=vegito-ai-nestor-pull-ollama-14b-%-model)

vegito-ai-nestor-pull-ollama-14b-models: $(VEGITO_AI_NESTOR_OLLAMA_14B_MODELS:%:14b=vegito-ai-nestor-pull-ollama-14b-%-model)
	@echo "All 14b models pulled successfully."
.PHONY: vegito-ai-nestor-pull-ollama-14b-models

VEGITO_AI_NESTOR_OLLAMA_16B_MODELS ?= \
 deepseek-coder-v2:16b \
 MFDoom/deepseek-coder-v2-tool-calling:16b
 
$(VEGITO_AI_NESTOR_OLLAMA_16B_MODELS:%:16b=vegito-ai-nestor-pull-ollama-16b-%-model):
	@echo "Pulling model $(@:vegito-ai-nestor-pull-ollama-16b-%-model=%) with ollama..."
	$(VEGITO_AI_NESTOR_OLLAMA) pull $(@:vegito-ai-nestor-pull-ollama-16b-%-model=%):16b
.PHONY: $(VEGITO_AI_NESTOR_OLLAMA_16B_MODELS:%:16b=vegito-ai-nestor-pull-ollama-16b-%-model)

vegito-ai-nestor-pull-ollama-16b-models: $(VEGITO_AI_NESTOR_OLLAMA_16B_MODELS:%:16b=vegito-ai-nestor-pull-ollama-16b-%-model)
	@echo "All 16b models pulled successfully."
.PHONY: vegito-ai-nestor-pull-ollama-16b-models

VEGITO_AI_NESTOR_OLLAMA_30B_A3B_MODELS ?= \
 qwen3:30b-a3b

$(VEGITO_AI_NESTOR_OLLAMA_30B_A3B_MODELS:%:30b-a3b=vegito-ai-nestor-pull-ollama-30b-a3b-%-model):
	@echo "Pulling model $(@:vegito-ai-nestor-pull-ollama-30b-a3b-%-model=%) with ollama..."
	$(VEGITO_AI_NESTOR_OLLAMA) pull $(@:vegito-ai-nestor-pull-ollama-30b-a3b-%-model=%):30b-a3b
.PHONY: $(VEGITO_AI_NESTOR_OLLAMA_30B_A3B_MODELS:%:30b-a3b=vegito-ai-nestor-pull-ollama-30b-a3b-%-model)

vegito-ai-nestor-pull-ollama-30b-a3b-models: $(VEGITO_AI_NESTOR_OLLAMA_30B_A3B_MODELS:%:30b-a3b=vegito-ai-nestor-pull-ollama-30b-a3b-%-model)
	@echo "All 30b-a3b models pulled successfully."
.PHONY: vegito-ai-nestor-pull-ollama-30b-a3b-models

VEGITO_LAB_OLLAMA ?= http://ollama.vegito.lab:11434

vegito-ai-nestor-hermes-deepseek-create:
	@OLLAMA_HOST=$(VEGITO_LAB_OLLAMA) ollama create hermes-deepseek-coder-v2:16b -f Modelfile.hermes-deepseek
.PHONY: vegito-ai-nestor-hermes-deepseek-create

vegito-ai-nestor-hermes-deepseek-32K-create:
	@OLLAMA_HOST=$(VEGITO_LAB_OLLAMA) ollama create hermes-deepseek-32K-coder-v2:16b -f Modelfile.hermes-deepseek-32K
.PHONY: vegito-ai-nestor-hermes-deepseek-32K-create

vegito-ai-nestor-hermes-qwen-create:
	@OLLAMA_HOST=$(VEGITO_LAB_OLLAMA) ollama create hermes-qwen-coder-128k -f Modelfile.hermes-qwen
.PHONY: vegito-ai-nestor-hermes-qwen-create