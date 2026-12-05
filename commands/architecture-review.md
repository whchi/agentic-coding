---
description: "Survey a codebase or module for worthwhile architectural improvements, with evidence and tradeoffs."
disable-model-invocation: true
---

# /architecture-review

Survey the requested area, including unchanged code. If the scope is broad, start with representative user paths and explain coverage. Keep the survey read-only. Implementation requires a separate instruction, which may already be present.

Trace a real change or behavior from its caller to the owning code and tests. Look for repeated coordination across modules, leaked implementation decisions, unclear ownership or difficult verification. Check local constraints and decisions that could justify the current design.

Use relevant skills when available. `zoom-out` maps an unfamiliar path, `module-boundaries` clarifies ownership, `maintainable-code-review` compares interfaces, `testing-strategy` identifies observable checks and `blast-radius` traces affected consumers. Use direct inspection for any missing capability. Skip unrelated analyses.

Rank only candidates with demonstrated friction. For each, give the affected path and source locations, a concrete change that is costly today, the smallest useful alternative, complexity removed, migration cost and how to preserve behavior. Explain when keeping the current design is preferable. Distinguish observed costs from estimates.

Finish with what is worth doing first, what can wait and material gaps in coverage. An empty recommendation is valid. A survey gives no merge verdict and creates no tickets or refactor plan by default.
