# Codeberg Integration Plan

**Reference Repository:** https://codeberg.org/xyrus02/apophysis-7x  
**Status:** DEFERRED TO PHASE 5-6  
**Timing:** After Phase 3 GPU Implementation Complete

---

## Overview

The Codeberg reference repository contains more recent upstream updates, particularly around thread limit handling. This document outlines the integration strategy.

---

## Why Defer?

1. **Phase Isolation:** GPU rendering is independent of thread management improvements
2. **Risk Mitigation:** Mid-phase rebases risk merge conflicts and implementation delays
3. **Clear Separation:** Implement GPU features first, then merge upstream improvements
4. **Validation:** Easier to validate GPU code on stable baseline

---

## Integration Timeline

| Phase | Activity |
|-------|----------|
| **Phase 3** | GPU rendering on current fork (Phase 0-1 base) |
| **Phase 4** | Continue controls implementation |
| **Phase 5** | Performance optimization + Codeberg comparison |
| **Phase 6** | Detailed review and potential rebase |
| **Phase 7** | Windows release with integrated improvements |

---

## Comparison Scope (Phase 5-6)

### Thread Management
- [ ] Thread pool sizing improvements
- [ ] Thread limit handling in rendering pipeline
- [ ] Synchronization primitives
- [ ] Deadlock prevention

### Rendering Pipeline
- [ ] Bucket filling algorithm changes
- [ ] Render thread improvements
- [ ] Progress reporting mechanisms
- [ ] Cancellation handling

### Memory Management
- [ ] Histogram allocation strategies
- [ ] Buffer management
- [ ] Memory pool optimizations
- [ ] Leak prevention

### RNG Handling
- [ ] Thread-safe random number generation
- [ ] Seed distribution across threads
- [ ] State preservation improvements

---

## Integration Decision Tree

```
Identify Codeberg changes
├─ Orthogonal to GPU rendering?
│  └─ YES → Merge directly into phase-0-1-complete
│  └─ NO → Review compatibility
│
├─ Improves thread management?
│  └─ YES → Beneficial for GPU work queue
│  └─ NO → Keep separate
│
├─ Affects rendering pipeline?
│  └─ YES → Validate GPU integration
│  └─ NO → Safe to merge
│
└─ Breaking changes?
   └─ YES → Create compatibility branch
   └─ NO → Proceed with rebase
```

---

## Rebase Strategy (If Applicable)

```
Current: phase-3-directx-integration
├─ Fork point: phase-0-1-complete (00b741a)
└─ 10 commits of Phase 3 work

Plan (Phase 5-6):
1. Identify compatible Codeberg commits
2. Create intermediate branch from Codeberg base
3. Cherry-pick Phase 3 commits onto new base
4. Validate all tests pass
5. Update phase-0-1-complete if rebase was beneficial
6. Continue with Phase 4-7 work
```

---

## Documentation Update (Phase 5)

After comparison, update:
- ARCHITECTURE.md (incorporate any design improvements)
- COMPATIBILITY.md (note Codeberg baseline differences)
- STATUS.md (record integration findings)
- CHANGELOG.md (document upstream sync)

---

## Success Criteria

- [ ] GPU rendering works identically on current and Codeberg bases
- [ ] No performance regression from upstream sync
- [ ] Thread improvements don't interfere with GPU work
- [ ] All Phase 3-7 deliverables remain achievable
- [ ] Clear documentation of integration decisions

---

## Current Decision

**CONTINUE Phase 3 on current fork.**

Codeberg integration will be performed after Phase 3 GPU implementation is complete and validated. This provides the best balance between:
- Rapid Phase 3 delivery
- Stable baseline for GPU work
- Future flexibility to integrate improvements

---

## See Also

- STATUS.md (project progress)
- ROADMAP.md (7-phase plan)
- ARCHITECTURE.md (GPU design)

