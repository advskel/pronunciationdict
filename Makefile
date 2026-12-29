# Developer commands. `make check` is the gate, the only definition of "green" (REQ-DEV-1).
# The rules are in docs/spec/02-architecture.md section 4; PLAN.md section 3 says what runs.
#
# Needs Xcode, SwiftLint, and Git LFS, and nothing else (REQ-DEV-10). Written for the GNU Make 3.81
# that comes with Xcode.

# Everything that holds Swift code.
SWIFT_PATHS := App Packages
# Every package. Each gets a lane of its own: its tests, then its coverage floor (REQ-DEV-6).
PACKAGES := PronounceFallback PronounceFlow PronounceGate PronounceKit PronouncePipeline PronounceStore
# Each lane of `make check` writes its log here (REQ-DEV-2, D-60).
GATE_LOGS := .gate
# The gate's own tool (D-57), built apart from the package's tests, so that the lanes can run it
# while the test lane rebuilds the package.
GATE_PACKAGE := Packages/PronounceGate
GATE_SCRATCH := $(GATE_PACKAGE)/.build/tool
GATE_TOOL ?= $(GATE_LOGS)/pronounce-gate
# Where the app lane builds, so that it never touches Xcode's own build folder.
APP_BUILD := .build/DerivedData
# Where the analyzer lane rebuilds the app from nothing (D-63).
APP_ANALYZE_BUILD := .build/AnalyzeDerivedData

# Packages resolve only to the versions their resolved-versions files in git fix: a missing file,
# or a manifest that no longer fits its file, fails the lane instead of resolving anew (REQ-SEC-2,
# R4-3). The app's builds do the same through Xcode.
RESOLVED_ONLY := --only-use-versions-from-resolved-file
XCODE_RESOLVED_ONLY := -disableAutomaticPackageResolution

LANES := format lint $(addprefix test-,$(PACKAGES)) app $(addprefix analyze-,$(PACKAGES)) analyze-app

.PHONY: help check fmt versions $(LANES) $(addprefix lane-,$(LANES)) check-faults \
	check-faults-inputs clean

help: ## List the targets
	@grep -hE '^[a-z$$][^#]*:.*## ' $(MAKEFILE_LIST) | sed -E 's/^[^#]*: ([a-z]+-%): /\1: /' | \
		awk 'BEGIN {FS = ":.*## "}; {printf "  %-14s %s\n", $$1, $$2}'

# `check-faults` runs the lanes of a copy with this repository's tool, already built. Only then is
# GATE_TOOL set from outside, and there is nothing to build.
ifeq ($(origin GATE_TOOL),file)
$(GATE_TOOL): $(GATE_PACKAGE)/Package.swift $(GATE_PACKAGE)/Package.resolved \
		$(shell find $(GATE_PACKAGE)/Sources -name '*.swift')
	@mkdir -p $(GATE_LOGS)
	swift build --package-path $(GATE_PACKAGE) --scratch-path $(GATE_SCRATCH) $(RESOLVED_ONLY)
	@cp "$$(swift build --package-path $(GATE_PACKAGE) --scratch-path $(GATE_SCRATCH) \
		$(RESOLVED_ONLY) --show-bin-path)/pronounce-gate" $(GATE_TOOL)
endif

fmt: ## Format every Swift file in place (swift-format, P-DEV-7)
	swift format --in-place --recursive $(SWIFT_PATHS)

versions: $(GATE_TOOL) ## Check Xcode, swift, and SwiftLint against 00-parameters.md (REQ-DEV-10, D-58, D-283)
	$(GATE_TOOL) versions

format: ## Lane: swift-format, checking only (REQ-DEV-3)
	swift format lint --strict --recursive $(SWIFT_PATHS)

lint: $(GATE_TOOL) ## Lane: SwiftLint, then the doc-comment checker (REQ-DEV-3, REQ-DEV-4)
	swiftlint lint --strict
	$(GATE_TOOL) docs $(SWIFT_PATHS)

$(addprefix test-,$(PACKAGES)): test-%: $(GATE_TOOL) ## Lane: one package's tests, in parallel, then its coverage floor (REQ-DEV-5, -6)
	swift test --package-path Packages/$* $(RESOLVED_ONLY) --parallel --enable-code-coverage
	$(GATE_TOOL) coverage "$$(swift test --package-path Packages/$* $(RESOLVED_ONLY) --show-codecov-path)" Packages/$*

# The app lane builds both configurations, one after the other, so that the code only a Release
# build compiles (the `#else` of each `#if DEBUG`, P-FB-4) is held to the same rules
# (REQ-DEV-2, D-276, R3-22). Both share one build folder, where Xcode keeps them apart.
app: ## Lane: the app builds in Debug and Release, warnings as errors, with no simulator (REQ-DEV-2, -7, D-56)
	xcodebuild -project PronunciationDict.xcodeproj -scheme PronunciationDict -configuration Debug \
		-destination 'generic/platform=iOS Simulator' -derivedDataPath $(APP_BUILD) \
		$(XCODE_RESOLVED_ONLY) -quiet build
	xcodebuild -project PronunciationDict.xcodeproj -scheme PronunciationDict -configuration Release \
		-destination 'generic/platform=iOS Simulator' -derivedDataPath $(APP_BUILD) \
		$(XCODE_RESOLVED_ONLY) -quiet build

# SwiftLint's analyzer rules on one build log. $(1) is the log, $(2) the folder of the code. A run
# that read no file checked nothing, and fails. That happens to the app when the repository is
# under a symbolic link such as /tmp or /var: Xcode writes such a path in its own way, and the
# analyzer then finds none of the app's files in the log.
define analyze
	@out=$$(swiftlint analyze --strict --compiler-log-path $(1) $(2) 2>&1); \
	status=$$?; echo "$$out"; \
	if echo "$$out" | grep -q 'in 0 files'; then \
		echo "error: the analyzer read no file of $(2) (D-63). Is the repository under /tmp or /var?"; \
		exit 1; fi; exit $$status
endef

# The error lines of a failed build log, or its last lines when it has none. A verbose, parallel
# build writes other files' commands after an error, so the log's tail can hide it (R1-44).
# $(1) is the log.
define build_errors
	{ grep -m 40 -E 'error:' $(1) || tail -n 40 $(1); }
endef

# Has SourceKit expand macros in a process of their own, by the build log $(1). Inside SwiftLint's
# process the macro server's cache corrupts memory after about a hundred test files, and SwiftLint
# crashed on PronouncePipeline once it had 109 (Xcode 27.3, R6).
PLUGIN_SERVER = $(shell xcrun --find swift-plugin-server)
define external_macros
	sed -i '' -E -e 's| -in-process-plugin-server-path [^ ]+||g' \
		-e 's| -plugin-path ([^ ]+)| -external-plugin-path \1\#$(PLUGIN_SERVER)|g' $(1)
endef

# SwiftLint's analyzer rules read the log of a full build, so each of these lanes first builds
# from nothing, in a build folder of its own (D-63). The app's is a Debug build, as Xcode builds
# while working: the app lane compiles the Release-only code with warnings as errors, and an
# analysis of a Release build would call unused what only Debug code uses (REQ-UI-24's line).
$(addprefix analyze-,$(PACKAGES)): analyze-%: ## Lane: a full rebuild of one package, then SwiftLint's analyzer rules (D-63)
	@mkdir -p $(GATE_LOGS) && rm -rf Packages/$*/.build/analyze
	swift build --package-path Packages/$* --scratch-path Packages/$*/.build/analyze \
		$(RESOLVED_ONLY) --build-tests -v > $(GATE_LOGS)/analyze-$*.build.txt 2>&1 \
		|| { $(call build_errors,$(GATE_LOGS)/analyze-$*.build.txt); exit 1; }
	@$(call external_macros,$(GATE_LOGS)/analyze-$*.build.txt)
	$(call analyze,$(GATE_LOGS)/analyze-$*.build.txt,Packages/$*)

analyze-app: ## Lane: a full rebuild of the app, then SwiftLint's analyzer rules (D-63)
	@mkdir -p $(GATE_LOGS)
	xcodebuild -project PronunciationDict.xcodeproj -scheme PronunciationDict \
		-configuration Debug -destination 'generic/platform=iOS Simulator' \
		-derivedDataPath $(APP_ANALYZE_BUILD) $(XCODE_RESOLVED_ONLY) \
		clean build > $(GATE_LOGS)/analyze-app.build.txt 2>&1 \
		|| { $(call build_errors,$(GATE_LOGS)/analyze-app.build.txt); exit 1; }
	$(call analyze,$(GATE_LOGS)/analyze-app.build.txt,App)

# One lane of `make check`: the lane's output goes to its own log, which is printed whole when the
# lane ends, with its time (REQ-DEV-2, D-60). $(1) is the lane.
define lane
	@start=$$(date +%s); $(MAKE) --no-print-directory $(1) > $(GATE_LOGS)/$(1).log 2>&1; \
	status=$$?; elapsed=$$(( $$(date +%s) - start )); \
	echo "===== lane $(1) ====="; cat $(GATE_LOGS)/$(1).log; \
	if [ $$status = 0 ]; then echo "===== lane $(1): passed in $${elapsed} s ====="; \
	else echo "===== lane $(1): FAILED in $${elapsed} s ====="; fi; exit $$status
endef

$(addprefix lane-,$(LANES)): lane-%:
	$(call lane,$*)

check: ## The gate: the versions, then every lane at once (REQ-DEV-1, -2)
	@mkdir -p $(GATE_LOGS) && rm -f $(GATE_LOGS)/*.log
	@start=$$(date +%s); \
	$(MAKE) --no-print-directory versions && \
	$(MAKE) --no-print-directory --keep-going -j$(words $(LANES)) $(addprefix lane-,$(LANES)); \
	status=$$?; \
	echo "===== make check: $$( [ $$status = 0 ] && echo passed || echo FAILED ) in $$(( $$(date +%s) - start )) s ====="; \
	exit $$status

# One planted fault: a copy of the repository gets the fault, and the lane must fail on it, for the
# fault's own reason; commands that change no file plant nothing, and fail (R6-23). The copy is made
# under the ignored `.build/`: under /tmp or /var the app's analyzer reads no file and fails
# whatever is planted (D-63, R1-43). $(1) is the fault's name, $(2) the lane, $(3) the text the
# lane's output must hold, and $(4) the commands that plant the fault, run inside the copy. A folder
# `fault-bin` in the copy comes first in the search path, for a stand-in tool.
define fault
	@mkdir -p .build && copy=$$(mktemp -d "$(CURDIR)/.build/fault.XXXXXX") && \
	rsync -a --exclude .git --exclude .build --exclude .gate --exclude .swiftpm ./ "$$copy/" && \
	(cd "$$copy" && $(4)) && \
	{ if diff -rq -x .git -x .build -x .gate -x .swiftpm -x raw -x work -x out . "$$copy" \
		> /dev/null; then \
		echo "fault $(1): its commands changed no file"; rm -rf "$$copy"; exit 1; \
	fi; } && \
	if PATH="$$copy/fault-bin:$$PATH" $(MAKE) --no-print-directory -C "$$copy" \
		GATE_TOOL="$(abspath $(GATE_TOOL))" $(2) > "$$copy/fault.log" 2>&1; then \
		echo "fault $(1): NOT CAUGHT by 'make $(2)'"; rm -rf "$$copy"; exit 1; \
	elif found=$$(grep -m1 -E $(3) "$$copy/fault.log"); then \
		echo "fault $(1): caught by 'make $(2)': $$(echo "$$found" | sed "s|/private$$copy/||; s|$$copy/||" | cut -c1-150)"; \
		rm -rf "$$copy"; \
	else \
		echo "fault $(1): 'make $(2)' failed, but not on the fault:"; cat "$$copy/fault.log"; \
		rm -rf "$$copy"; exit 1; \
	fi
endef

# What the app lane's output holds for a fault that is an unused value (R8). Xcode prints the
# compiler's error line, but under load, in about one run of twenty, it leaves the text out and says
# only that a command "failed with exit code 1 but produced no further output", and then names the
# command: the SwiftCompile of the fault's own file. That line is the fault's too, and no other
# failure of the build names a compile of `Fault.swift`.
FAULT_XCODE_ERROR := 'Fault.swift.*error:.*never used|^SwiftCompile .*/Fault.swift \(in target'

# The faults are written with printf, one line of Swift for each argument.
FAULT_SOURCES := Packages/PronouncePipeline/Sources/PronouncePipeline
FAULT_TESTS := Packages/PronouncePipeline/Tests/PronouncePipelineTests
FAULT_KIT := Packages/PronounceKit/Sources/PronounceKit
# Enough untested lines to pull a whole package's coverage under the floor (REQ-DEV-6), which is
# measured over the package. The largest, PronouncePipeline, has 19,119 lines, 95.9% of them tested,
# so 1,300 lines would do (December 23, 2026); 3,000 do up to 33,000 lines, 98% of them tested.
FAULT_UNTESTED_LINES := 3000
FAULT_UNUSED := '/// A fault.' 'internal enum Fault {' '    /// Does nothing.' \
	'    internal static func run() {' '        let unused = 1' '    }' '}'
# A test that fails, a test that warns, and an import nothing uses. The first is expanded late,
# when HASH, defined below, is set.
FAULT_FAILING_TEST = 'import Testing' '' '/// A fault.' 'internal struct FaultTests {' '    @Test' \
	'    internal func `REQ-DEV-5 a fault`() {' '        $(HASH)expect(Bool(false))' '    }' '}'
FAULT_WARNING_TEST := 'import Testing' '' '/// A fault.' 'internal struct FaultTests {' '    @Test' \
	'    internal func `REQ-DEV-5 a fault`() {' '        let unused = 1' '    }' '}'
FAULT_UNUSED_IMPORT := 'import Foundation' '' '/// A fault.' 'internal enum Fault {}'
# Swift code with FAULT_UNTESTED_LINES lines that no test runs.
FAULT_UNTESTED = { printf '%s\n' '/// A fault.' 'internal enum Fault {' '    /// Does nothing.' \
	'    internal static func run() {'; seq 1 $(FAULT_UNTESTED_LINES) | sed 's/.*/        print(&)/'; \
	printf '%s\n' '    }' '}'; }

# The inputs the gate pins: the data version and the committed dictionary against data/sources.json,
# the override list, the drop list, and the list of Chinese names (D-212, D-228, D-282, R8-22), and
# the resolved versions (REQ-SEC-2). The copy is under the repository's `.build/`, so git still reads
# the last commit there. Each fault first puts back the last commit's pinned inputs where it needs a
# known start.
FAULT_LAST_MANIFEST := git show HEAD:data/sources.json > data/sources.json
FAULT_LAST_INPUTS := $(FAULT_LAST_MANIFEST) && git show HEAD:data/overrides.jsonl > data/overrides.jsonl \
	&& git show HEAD:data/drops.tsv > data/drops.tsv && git show HEAD:data/pinyin.tsv > data/pinyin.tsv
# A drop-list row for a pronunciation the committed dictionary has: the override of Quincy.
FAULT_DROP_ROW := 'Quincy\tplace\tQuincy, Massachusetts\ten-US\tˈkwɪnzi\toverride\tA fault\thttps://example.com/\t2026-12-19'

check-faults-inputs: $(GATE_TOOL) ## Plant a fault in each pinned input and see its lane fail (R4-22, R4-3)
	$(call fault,a changed manifest under the last data version,test-PronouncePipeline,'data/sources.json.* changed since the last commit. and the data version is still', \
		$(FAULT_LAST_INPUTS) && sed -i '' 's/"Override list"/"Override list changed"/' data/sources.json)
	$(call fault,a changed dictionary under the last data version,test-PronouncePipeline,'App/Resources/dictionary.sqlite changed since the last commit. and the data version is still', \
		$(FAULT_LAST_INPUTS) && printf 'x' >> App/Resources/dictionary.sqlite)
	$(call fault,a data version the dictionary does not carry,test-PronouncePipeline,'App/Resources/dictionary.sqlite has the data version .* and data/sources.json', \
		sed -i '' 's/^  "date": "[0-9-]*"/  "date": "2099-01-01"/' data/sources.json)
	$(call fault,an override line that is not first in its entry,test-PronouncePipeline,'the override line of Quincy \(place\) is not first in the dictionary', \
		sed -i '' 's/ˈkwɪnzi/ˈkwɪnsi/' data/overrides.jsonl)
	$(call fault,a drop-list pronunciation still in the dictionary,test-PronouncePipeline,'ˈkwɪnzi. which data/drops.tsv removes from Quincy. is in the dictionary', \
		printf '%b\n' $(FAULT_DROP_ROW) >> data/drops.tsv)
	$(call fault,a changed list of Chinese names under the last data version,test-PronouncePipeline,'data/pinyin.tsv.* changed since the last commit. and the data version is still', \
		$(FAULT_LAST_INPUTS) && sed -i '' '2s/unmarked$$/shared/' data/pinyin.tsv)
	$(call fault,a row of the list of Chinese names that names no entry,test-PronouncePipeline,'D-485 every row of the list of Chinese names.*(failed|recorded an issue)', \
		printf '%b\n' 'Xyzzyqwx\tname\t\tunmarked' >> data/pinyin.tsv)
	$(call fault,a review answer with a symbol no pronunciation has,test-PronouncePipeline,'REQ-REV-3 every accepted answer.*(failed|recorded an issue)', \
		sed -i '' 's/ˈæfɛkt/ˈæfɛkq/' data/review/senses-*.jsonl)
	@# One fault in each later list of the review (REQ-REV-3, R7-40).
	$(call fault,a link of contexts that is no secure address,test-PronouncePipeline,'REQ-REV-9 every accepted.*[.]contexts .*isLinked', \
		sed -i '' 's|"link":"https://|"link":"http://|' data/review/contexts-1.jsonl)
	$(call fault,a corrected description of search with a bar,test-PronouncePipeline,'REQ-REV-9 every accepted.*[.]search .*isCorrection', \
		sed -i '' 's/"to":"/&|/' data/review/search-*.jsonl)
	$(call fault,an explainer of order too long for a card,test-PronouncePipeline,'REQ-REV-6 every accepted.*[.]order .*keepsRules', \
		sed -i '' 's/"use":{"[0-9]*":"/&a text too long to stand on any card /' data/review/order-1.jsonl)
	$(call fault,an answer of say given twice,test-PronouncePipeline,'REQ-REV-6 every accepted.*[.]say .*inserted', \
		sed -i '' '1p' data/review/say-2.jsonl)
	$(call fault,a look that names no change,test-PronouncePipeline,'REQ-REV-10 every accepted look.*isHash', \
		sed -i '' 's/"id":"/&x/' data/review/looks-1.jsonl)
	$(call fault,a sound of sounds that is no pronunciation,test-PronouncePipeline,'REQ-REV-15 every accepted.*isStored', \
		sed -i '' 's/"right":\["/&q/' data/review/sounds-1.jsonl)
	$(call fault,an answer of natives with a language that is no language,test-PronouncePipeline,'REQ-REV-16 every accepted.*isNativeForm', \
		sed -i '' 's/"lang":"zh"/"lang":"zz9"/' data/review/natives-1.jsonl)
	@# A line of a direct list that no check accepts, with its file's hash put right in the log (R8-23).
	$(call fault,a line of direct answers that no check accepts,test-PronouncePipeline,'REQ-GEN-12 every line of the files read.*(failed|recorded an issue)', \
		sed -i '' '1s/ˌwɑɹɪnˈtʃɔn/ˌwɑɹɪnˈtʃqn/' data/direct/missing-names/00001.txt && \
		sed -i '' "/missing-names\/00001/s/[0-9a-f]\{64\}/$$(shasum -a 256 data/direct/missing-names/00001.txt | cut -d' ' -f1)/" \
		data/direct/missing-names/log.jsonl)
	$(call fault,a missing resolved-versions file,test-PronounceStore,'a resolved file is required', \
		rm Packages/PronounceStore/Package.resolved)
	@echo "check-faults-inputs: every planted fault was caught"

check-faults: $(GATE_TOOL) check-faults-inputs ## Plant a fault for each check and see its lane fail (PLAN.md M0); slow
	$(call fault,a badly formatted file,format,'Fault.swift.*Spacing', \
		printf '%s\n' '/// A fault.' 'internal let kFault=1' > App/Fault.swift)
	$(call fault,a lint error,lint,'Fault.swift.*empty_count', \
		printf '%s\n' '/// A fault.' 'internal let kFault = [1].count == 0' > App/Fault.swift)
	$(call fault,a doc comment without its parameter,lint,"Fault.swift.*no entry for the parameter 'value'", \
		printf '%s\n' '/// A fault.' 'internal enum Fault {' '    /// Does nothing.' \
		'    internal static func twice(value: Int) -> Int { value + value }' '}' > $(FAULT_SOURCES)/Fault.swift)
	$(call fault,a compiler warning in a package,test-PronounceKit,'Fault.swift.*error:.*never used', \
		printf '%s\n' $(FAULT_UNUSED) > $(FAULT_KIT)/Fault.swift)
	$(call fault,a compiler warning in the app,app,$(FAULT_XCODE_ERROR), \
		printf '%s\n' $(FAULT_UNUSED) > App/Fault.swift)
	$(call fault,a compiler warning in the app's Release-only code,app,$(FAULT_XCODE_ERROR), \
		printf '%s\n' '$(HASH)if !DEBUG' $(FAULT_UNUSED) '$(HASH)endif' > App/Fault.swift)
	$(call fault,a compiler warning in a package the app links,app,$(FAULT_XCODE_ERROR), \
		printf '%s\n' $(FAULT_UNUSED) > $(FAULT_KIT)/Fault.swift)
	$(call fault,an unused import,analyze-PronouncePipeline,'Fault.swift.*unused_import', \
		printf '%s\n' 'import Foundation' '' '/// A fault.' 'internal enum Fault {}' \
		> $(FAULT_SOURCES)/Fault.swift)
	$(call fault,a failing test,test-PronouncePipeline,'REQ-DEV-5 a fault.*(failed|recorded an issue)', \
		printf '%s\n' 'import Testing' '' '/// A fault.' 'internal struct FaultTests {' '    @Test' \
		'    internal func `REQ-DEV-5 a fault`() {' '        $(HASH)expect(Bool(false))' '    }' '}' \
		> $(FAULT_TESTS)/FaultTests.swift)
	$(call fault,coverage under the floor,test-PronouncePipeline,'coverage: error: under the floor', \
		{ printf '%s\n' '/// A fault.' 'internal enum Fault {' '    /// Does nothing.' \
		'    internal static func run() {'; seq 1 $(FAULT_UNTESTED_LINES) | sed 's/.*/        print(&)/'; \
		printf '%s\n' '    }' '}'; } > $(FAULT_SOURCES)/Fault.swift)
	$(call fault,a stale fixture dictionary,test-PronouncePipeline,'REQ-DEV-8 the fixture dictionary matches its records.*(failed|recorded an issue)', \
		sed -i '' 's/ˈpibədi/ˈpibɑdi/' data/fixtures/wikipedia.jsonl)
	$(call fault,a committed dictionary that is not a database,test-PronouncePipeline,'REQ-DEV-8 the committed dictionary.*(failed|recorded an issue)', \
		printf '%s\n' 'version https://git-lfs.github.com/spec/v1' > App/Resources/dictionary.sqlite)
	$(call fault,an override pronunciation changed without a new check,test-PronouncePipeline,'D-182 every override line has its row.*(failed|recorded an issue)', \
		sed -i '' 's/ˈkwɪnzi/ˈkwɪnsi/' data/overrides.jsonl)
	$(call fault,another SwiftLint version,versions,'SwiftLint \(P-VER-9\) is "0.0.0"', \
		mkdir fault-bin && printf '%s\n' '$(HASH)!/bin/sh' 'echo 0.0.0' > fault-bin/swiftlint && \
		chmod +x fault-bin/swiftlint)
	$(call fault,another Swift version,versions,'swift \(P-VER-5\) is "Swift 0.0"', \
		mkdir fault-bin && printf '%s\n' '$(HASH)!/bin/sh' 'echo Apple Swift version 0.0.1' \
		> fault-bin/swift && chmod +x fault-bin/swift)
	$(call fault,another Xcode version,check,'Xcode \(P-VER-5\) is "Xcode 0.0"', \
		mkdir fault-bin && printf '%s\n' '$(HASH)!/bin/sh' 'echo Xcode 0.0' > fault-bin/xcodebuild && \
		chmod +x fault-bin/xcodebuild)
	@# A fault in every other lane (R1-43).
	$(call fault,a failing test in PronounceKit,test-PronounceKit,'REQ-DEV-5 a fault.*(failed|recorded an issue)', \
		printf '%s\n' $(FAULT_FAILING_TEST) > Packages/PronounceKit/Tests/PronounceKitTests/FaultTests.swift)
	$(call fault,a failing test in PronounceStore,test-PronounceStore,'REQ-DEV-5 a fault.*(failed|recorded an issue)', \
		printf '%s\n' $(FAULT_FAILING_TEST) > Packages/PronounceStore/Tests/PronounceStoreTests/FaultTests.swift)
	$(call fault,a failing test in PronounceFlow,test-PronounceFlow,'REQ-DEV-5 a fault.*(failed|recorded an issue)', \
		printf '%s\n' $(FAULT_FAILING_TEST) > Packages/PronounceFlow/Tests/PronounceFlowTests/FaultTests.swift)
	$(call fault,a failing test in PronounceFallback,test-PronounceFallback,'REQ-DEV-5 a fault.*(failed|recorded an issue)', \
		printf '%s\n' $(FAULT_FAILING_TEST) > Packages/PronounceFallback/Tests/PronounceFallbackTests/FaultTests.swift)
	$(call fault,a failing test in PronounceGate,test-PronounceGate,'REQ-DEV-5 a fault.*(failed|recorded an issue)', \
		printf '%s\n' $(FAULT_FAILING_TEST) > Packages/PronounceGate/Tests/PronounceGateTests/FaultTests.swift)
	$(call fault,coverage under the floor in PronounceKit,test-PronounceKit,'coverage: error: under the floor', \
		$(FAULT_UNTESTED) > $(FAULT_KIT)/Fault.swift)
	$(call fault,coverage under the floor in PronounceStore,test-PronounceStore,'coverage: error: under the floor', \
		$(FAULT_UNTESTED) > Packages/PronounceStore/Sources/PronounceStore/Fault.swift)
	$(call fault,coverage under the floor in PronounceFlow,test-PronounceFlow,'coverage: error: under the floor', \
		$(FAULT_UNTESTED) > Packages/PronounceFlow/Sources/PronounceFlow/Fault.swift)
	$(call fault,coverage under the floor in PronounceFallback,test-PronounceFallback,'coverage: error: under the floor', \
		$(FAULT_UNTESTED) > Packages/PronounceFallback/Sources/PronounceFallback/Fault.swift)
	$(call fault,coverage under the floor in PronounceGate,test-PronounceGate,'coverage: error: under the floor', \
		$(FAULT_UNTESTED) > Packages/PronounceGate/Sources/PronounceGate/Fault.swift)
	$(call fault,a compiler warning in a test target,test-PronounceStore,'FaultTests.swift.*error:.*never used', \
		printf '%s\n' $(FAULT_WARNING_TEST) > Packages/PronounceStore/Tests/PronounceStoreTests/FaultTests.swift)
	$(call fault,an unused import in PronounceKit,analyze-PronounceKit,'Fault.swift.*unused_import', \
		printf '%s\n' $(FAULT_UNUSED_IMPORT) > $(FAULT_KIT)/Fault.swift)
	$(call fault,an unused import in PronounceStore,analyze-PronounceStore,'Fault.swift.*unused_import', \
		printf '%s\n' $(FAULT_UNUSED_IMPORT) > Packages/PronounceStore/Sources/PronounceStore/Fault.swift)
	$(call fault,an unused import in PronounceFlow,analyze-PronounceFlow,'Fault.swift.*unused_import', \
		printf '%s\n' $(FAULT_UNUSED_IMPORT) > Packages/PronounceFlow/Sources/PronounceFlow/Fault.swift)
	$(call fault,an unused import in PronounceFallback,analyze-PronounceFallback,'Fault.swift.*unused_import', \
		printf '%s\n' $(FAULT_UNUSED_IMPORT) > Packages/PronounceFallback/Sources/PronounceFallback/Fault.swift)
	$(call fault,an unused import in PronounceGate,analyze-PronounceGate,'Fault.swift.*unused_import', \
		printf '%s\n' 'internal import Foundation' '' '/// A fault.' 'internal enum Fault {}' \
		> Packages/PronounceGate/Sources/PronounceGate/Fault.swift)
	$(call fault,an unused import in the app,analyze-app,'Fault.swift.*unused_import', \
		printf '%s\n' $(FAULT_UNUSED_IMPORT) > App/Fault.swift)
	$(call fault,a badly formatted test file,format,'FaultTests.swift.*Spacing', \
		printf '%s\n' '/// A fault.' 'internal let kFault=1' > Packages/PronounceFlow/Tests/PronounceFlowTests/FaultTests.swift)
	$(call fault,a test helper without a doc comment,lint,'FaultTests.swift.*no doc comment', \
		printf '%s\n' 'import Testing' '' '/// A fault.' 'internal struct FaultTests {' \
		'    private let helper = 1' '}' > Packages/PronounceFlow/Tests/PronounceFlowTests/FaultTests.swift)
	@echo "check-faults: every planted fault was caught"

# A `#` that a recipe can hold.
HASH := \#

clean: ## Remove build output and the gate's logs
	rm -rf $(GATE_LOGS) .build $(addsuffix /.build,$(addprefix Packages/,$(PACKAGES)))
