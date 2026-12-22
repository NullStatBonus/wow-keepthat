.PHONY: test test-lua test-py test-ct check catalog plan

# test also runs the ct tests when the CheckThat tools are found (CT, default ct), and says so when it skips them.
test: test-lua test-py
	@if command -v $(firstword $(CT)) >/dev/null 2>&1; then $(MAKE) --no-print-directory test-ct; else echo "test: skipping test-ct ($(CT) not found)"; fi

# luajit tests/run.lua [pattern] runs a subset, e.g. luajit tests/run.lua core
test-lua:
	@luajit tests/run.lua

test-py:
	@PYTHONDONTWRITEBYTECODE=1 python3 -m unittest discover -s tools -p 'test_*.py'

# Regenerate both clients' catalogs (downloads DB2 tables to tools/.cache on first run).
catalog:
	@python3 tools/build-catalog.py --client era
	@python3 tools/build-catalog.py --client forever
	@python3 tools/build-routes.py --client era
	@python3 tools/build-routes.py --client forever

# The checks before a tester runs the in-game test plan, with the installed CheckThat tools: validate, compile to
# build/<plan>.ct, replay-flow, lines and offline. Install them once with `make install-skill BIN_DIR=$$HOME/bin`
# in CheckThat (its docs/skills.md), or set CT=<command>, such as CT="python3 .checkthat/tools/ct.py" (CI does this).
# Not part of check.
CT ?= ct
PLANS := plans/keepthat.yaml plans/keepthat.display.yaml plans/keepthat.settings.yaml plans/keepthat.data.yaml
plan:
	@command -v $(firstword $(CT)) >/dev/null 2>&1 || { echo "plan: no CheckThat tools ($(CT) not found); install them with make install-skill BIN_DIR=\$$HOME/bin in CheckThat, or set CT=<path to ct>" >&2; exit 1; }
	@mkdir -p build
	@for p in $(PLANS); do n=$$(basename $$p .yaml); \
		$(CT) validate $$p --addon-src KeepThat && \
		$(CT) compile $$p -o build/$$n.ct && \
		$(CT) replay-flow $$p && \
		$(CT) lines $$p --addon-src KeepThat --strict || exit 1; done
	@$(CT) offline plans/keepthat.yaml --addons . --client both

# ct test: whole-addon tests in CheckThat's fake client, on both clients.
test-ct:
	@command -v $(firstword $(CT)) >/dev/null 2>&1 || { echo "test-ct: no CheckThat tools ($(CT) not found)" >&2; exit 1; }
	@$(CT) test KeepThat --tests tests/ct

# The same checks the release workflow runs.
check:
	@for toc in KeepThat/KeepThat_*.toc; do sh tools/check-toc.sh "$$toc" || exit 1; done
	@sh tools/check-tocs-match.sh
	@bash tools/check-embeds.sh
	@sh tools/check-version.sh

.PHONY: check-libraries
check: check-libraries
check-libraries:
	@mkdir -p build
	@python3 tools/library_pins.py > build/libraries.json
	@if command -v conftest >/dev/null; then \
		conftest verify --policy policy && conftest test build/libraries.json --policy policy; \
	else \
		opa test policy && opa eval --fail -d policy -i build/libraries.json 'data.main.valid'; \
	fi

.PHONY: test-fast ci smoke integration test-full
test-fast:
	@for file in tests/test_*.lua; do test "$$file" != "tests/$$FOCUS" || exit 0; done; echo "Use make test-fast FOCUS=test_core.lua"; exit 1
	@luajit tests/run.lua "tests/$$FOCUS"

ci: check test-lua test-py smoke

# Load only packaged code so untracked local files cannot hide missing dependencies.
smoke:
	@set -e; stage=$$(mktemp -d); \
	trap 'rm -rf "$$stage"' EXIT; \
	mkdir "$$stage/tests"; cp tests/ct/test_startup.lua "$$stage/tests/"; \
	if [ -n "$$PACKAGE" ]; then unzip -q "$$PACKAGE" -d "$$stage"; else \
	    git ls-files -z KeepThat > "$$stage/manifest"; \
	    tar -cf "$$stage/addon.tar" --null -T "$$stage/manifest"; \
	    tar -xf "$$stage/addon.tar" -C "$$stage"; \
	fi; \
	$(CT) test "$$stage/KeepThat" --tests "$$stage/tests" --client both --name "the addon loads and starts on a fresh account"

integration: test-ct plan

test-full: test-lua test-py integration

include tools/verification.mk
