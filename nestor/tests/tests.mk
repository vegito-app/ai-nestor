VEGITO_AI_NESTOR_TESTS_DIR ?= $(VEGITO_DIR)/tests
VEGITO_AI_NESTOR_TESTS_ROBOT_DIR ?= $(VEGITO_AI_NESTOR_TESTS_DIR)/robot
VEGITO_AI_NESTOR_TESTS_IMAGE_VERSION ?= $(VEGITO_LOCAL_PUBLIC_IMAGES_BASE_NAME):vegito-ai-nestor-tests-$(VERSION)

VEGITO_AI_NESTOR_TESTS_ROBOT ?= \
	cli \
	server \
# 	cold-start

VEGITO_AI_NESTOR_TESTS_ROBOTFRAMEWORK_ROBOT ?= \
  $(VEGITO_AI_NESTOR_DOCKER_COMPOSE) exec \
  -e VEGITO_AI_NESTOR_BASE_URL=$(VEGITO_AI_NESTOR_BASE_URL) \
  robotframework robot

$(VEGITO_AI_NESTOR_TESTS_ROBOT:%=vegito-tests-robot-%): 
	@echo "Running robot test $(@:vegito-tests-robot-%=%)..."
	$(VEGITO_AI_NESTOR_TESTS_ROBOTFRAMEWORK_ROBOT) --outputdir $(VEGITO_AI_NESTOR_TESTS_ROBOT_DIR)/output \
		$(VEGITO_AI_NESTOR_TESTS_ROBOT_DIR)/$(@:vegito-tests-robot-%=%).robot
.PHONY: $(VEGITO_AI_NESTOR_TESTS_ROBOT:%=vegito-tests-robot-%)

vegito-tests-robot-all: $(VEGITO_AI_NESTOR_TESTS_ROBOT:%=vegito-tests-robot-%)
	@echo "✅ All robot tests executed successfully."
.PHONY: vegito-tests-robot-all

vegito-tests-container-up: vegito-tests-container-rm
	@echo "Starting tests application container..."
	$(VEGITO_AI_NESTOR_TESTS_DIR)/container-up.sh
.PHONY: vegito-tests-container-up
