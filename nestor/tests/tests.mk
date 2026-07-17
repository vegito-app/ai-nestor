NESTOR_TESTS_DIR ?= $(VEGITO_DIR)/tests
NESTOR_TESTS_ROBOT_DIR ?= $(NESTOR_TESTS_DIR)/robot
NESTOR_TESTS_IMAGE_VERSION ?= $(VEGITO_LOCAL_PUBLIC_IMAGES_BASE_NAME):nestor-tests-$(VERSION)

NESTOR_TESTS_ROBOT ?= \
	cli \
	server \
# 	cold-start

NESTOR_TESTS_ROBOTFRAMEWORK_ROBOT ?= \
  $(NESTOR_DOCKER_COMPOSE) exec \
  -e NESTOR_BASE_URL=$(NESTOR_BASE_URL) \
  robotframework robot

$(NESTOR_TESTS_ROBOT:%=vegito-tests-robot-%): 
	@echo "Running robot test $(@:vegito-tests-robot-%=%)..."
	$(NESTOR_TESTS_ROBOTFRAMEWORK_ROBOT) --outputdir $(NESTOR_TESTS_ROBOT_DIR)/output \
		$(NESTOR_TESTS_ROBOT_DIR)/$(@:vegito-tests-robot-%=%).robot
.PHONY: $(NESTOR_TESTS_ROBOT:%=vegito-tests-robot-%)

vegito-tests-robot-all: $(NESTOR_TESTS_ROBOT:%=vegito-tests-robot-%)
	@echo "✅ All robot tests executed successfully."
.PHONY: vegito-tests-robot-all

vegito-tests-container-up: vegito-tests-container-rm
	@echo "Starting tests application container..."
	$(NESTOR_TESTS_DIR)/container-up.sh
.PHONY: vegito-tests-container-up
