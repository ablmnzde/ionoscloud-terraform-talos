SHELL := /bin/sh

.PHONY: fmt init validate lint docs pre-commit

fmt:
	terraform fmt -recursive .

init:
	terraform init -backend=false

validate:
	terraform validate

lint:
	tflint --init
	tflint --recursive

docs:
	terraform-docs markdown table --output-file README.md --output-mode inject .

pre-commit:
	pre-commit run --all-files
