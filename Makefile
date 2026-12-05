SWIFT ?= swift

.PHONY: test test-core test-server serve

test: test-core test-server

test-core:
	$(SWIFT) test --package-path core

test-server:
	npm test --prefix server

serve:
	npm start --prefix server
