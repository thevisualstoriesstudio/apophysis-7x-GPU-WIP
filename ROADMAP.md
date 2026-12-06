# Apophysis 7X – Progressive GPU Rendering - Roadmap

**Version:** 0.1.0  
**Last Updated:** 2026-12-06  
**Target Release:** v0.5.0 (Beta with full GPU support)

---

## Executive Summary

This roadmap defines the progressive implementation of GPU-accelerated fractal flame rendering for Apophysis 7X. The project preserves the original CPU renderer while introducing:

1. **DirectCompute-based GPU rendering** using Direct3D 11 compute shaders
2. **Progressive rendering** with configurable batch sizes and iteration budgets
3. **Rendering controls** (Pause, Resume, Stop) with preserved accumulated state
4. **Compatibility validation** against the original CPU renderer
5. **Windows release** through GitHub Actions

---

## Phase 0: Repository & Architecture Audit (IN PROGRESS)

**Goal:** Understand existing rendering pipeline and GPU feasibility

**Key Activities:**
- Analyze RenderingCommon.pas, RenderingInterface.pas, RenderingImplementation.pas
- Review RenderThread.pas for iteration structure and cancellation
- Review BucketFillerThread.pas for bucket filling algorithm
- Examine ImageMaker.pas for preview generation
- Identify random number generation mechanism
- Map all variation implementations (60+ variations)
- Assess DirectCompute feasibility

**Deliverables:**
- Technical feasibility report (FEASIBILITY.md)
- Architecture proposal (ARCHITECTURE.md)
- Compatibility matrix (COMPATIBILITY.md)
- Decision on GPU technology

**Estimated Duration:** 2-3 days

**Success Criteria:**
- Clear understanding of rendering pipeline
- DirectCompute selected as target GPU API
- GPU memory and buffer requirements estimated
- Risk assessment completed

---

## Phase 1: Rendering Pipeline Preparation (NEXT)

**Goal:** Isolate and document the rendering pipeline for GPU integration

**Key Activities:**
- Create abstraction layers for iteration, histogram, and preview
- Implement baseline CPU renderer tests
- Document iteration flow: transform selection → point iteration → histogram
- Implement simple test harness for rendering validation
- Create regression test suite with 10-15 representative flame files
- Establish baseline performance metrics

**Deliverables:**
- Updated RenderingInterface.pas with abstraction points
- BaselineRenderer.pas with isolated rendering loop
- RegressionTests.pas with 15 test cases
- Baseline performance benchmarks (CPU only)

**Estimated Duration:** 3-4 days

**Success Criteria:**
- CPU renderer output validated against reference images
- Test harness produces reproducible results
- Baseline performance documented

---

## Phase 2: GPU Backend Implementation

**Goal:** Implement DirectCompute-based iteration and accumulation

**Key Activities:**
- Create GPUDevice.pas for DirectX initialization and device management
- Implement shader compilation and caching (GPUShaders.pas)
- Create compute shader for point iteration (IterationKernel.hlsl)
- Implement GPU buffer management (GPUBuffers.pas)
- Map transforms and variations to GPU computation
- Implement histogram accumulation on GPU
- Implement 32-bit integer fixed-point color accumulation

**Deliverables:**
- GPUDevice.pas - Direct3D 11 initialization and management
- GPUShaders.pas - Shader compilation and error handling
- GPUBuffers.pas - GPU memory management
- IterationKernel.hlsl - Compute shader for point iteration
- Support for initially ~40-50 variations

**Estimated Duration:** 7-10 days

**Success Criteria:**
- GPU iteration produces results (validation against CPU)
- Histogram accumulation works correctly
- GPU device initialization handles missing/incompatible hardware
- Shader compilation succeeds with no runtime errors
- Memory management is correct (no leaks)

---

## Phase 3: Progressive Rendering

**Goal:** Implement batched rendering with preserved accumulated state

**Key Activities:**
- Implement GPURenderer.pas extending TBaseRenderer
- Create batch rendering loop (default: 50M iterations/batch)
- Preserve GPU histogram between batches
- Implement preview update frequency control
- Implement iteration budget tracking
- Create progress reporting mechanism

**Deliverables:**
- GPURenderer.pas - Progressive GPU rendering implementation
- Configurable batch size and preview update frequency
- Iteration budget tracking
- Updated ImageMaker.pas to handle progressive updates

**Estimated Duration:** 4-5 days

**Success Criteria:**
- Progressive rendering produces image updates every 1-2 seconds
- Preview quality improves with each batch
- No data loss between batches
- Iteration counting is accurate
- CPU usage remains low during GPU rendering

---

## Phase 4: Rendering Controls

**Goal:** Implement Pause, Resume, and Stop controls

**Key Activities:**
- Extend RenderingInterface with control methods
- Implement GPU state preservation on pause
- Implement resume from preserved state
- Implement graceful stop with resource cleanup
- Add controls to main UI (if applicable)
- Handle edge cases (pause during batch, stop during GPU transfer)

**Deliverables:**
- Updated RenderingInterface.pas with Pause/Resume/Stop
- GPURenderer.pas extended with state management
- Updated ImageMaker.pas to handle paused rendering
- UI controls for Pause/Resume/Stop (optional)

**Estimated Duration:** 3-4 days

**Success Criteria:**
- Pause stops GPU batches while preserving state
- Resume continues rendering from preserved state
- Stop releases GPU resources and completes gracefully
- No rendering artifacts or data corruption
- UI remains responsive during Pause/Resume/Stop operations

---

## Phase 5: Compatibility & Quality Validation

**Goal:** Validate GPU output against CPU renderer

**Key Activities:**
- Run regression tests: GPU vs. CPU on 15+ flame files
- Validate transform behavior
- Validate variation behavior
- Validate color distribution
- Validate density distribution
- Validate gamma and vibrancy
- Document statistical differences
- Create compatibility matrix for variations

**Deliverables:**
- Regression test results (GPU vs. CPU)
- COMPATIBILITY.md with variation matrix
- Validation report with statistical analysis
- Known limitations documented
- Fallback mechanism for unsupported variations

**Estimated Duration:** 3-4 days

**Success Criteria:**
- 90%+ pixel-level compatibility with CPU renderer
- All regression tests pass
- Documented variance explained by parallel sampling
- Compatibility matrix complete
- No visual artifacts in GPU output

---

## Phase 6: Performance Optimisation

**Goal:** Optimize GPU and preview rendering

**Key Activities:**
- Profile GPU kernel execution
- Optimize shader algorithms
- Optimize memory transfers
- Optimize preview generation on CPU
- Tune batch size for responsiveness vs. performance
- Benchmark on various GPU hardware (NVIDIA, AMD, Intel)
- Create performance report

**Deliverables:**
- BENCHMARKS.md with detailed metrics
- Optimized IterationKernel.hlsl
- Tuned batch size defaults
- Performance comparisons (GPU vs. CPU)

**Estimated Duration:** 3-5 days

**Success Criteria:**
- GPU rendering is 10-50x faster than CPU (target-dependent)
- Preview updates are responsive (1-2 FPS minimum)
- Memory usage is acceptable (<2GB for high-resolution renders)
- Benchmarks demonstrate performance gains
- Variance across different GPU hardware documented

---

## Phase 7: Windows Release & GitHub Actions

**Goal:** Create reproducible Windows build and GitHub Actions workflow

**Key Activities:**
- Analyze current build.cmd and compiler requirements
- Determine Delphi licensing for GitHub Actions
- Create GitHub Actions workflow (windows-latest runner)
- Build Release executable with all dependencies
- Test executable on clean Windows VM
- Create distribution package (ZIP)
- Create GitHub Release with Windows package
- Document build and runtime requirements

**Deliverables:**
- .github/workflows/release.yml - GitHub Actions workflow
- Release version: v0.5.0
- Downloadable Windows ZIP package
- Release notes and documentation
- Build instructions for local developers

**Estimated Duration:** 2-3 days

**Success Criteria:**
- GitHub Actions workflow triggers and completes
- Executable runs on Windows 10/11
- All dependencies included in release package
- Release is downloadable and usable
- Build process is reproducible and documented

---

## Post-Release Roadmap (Future)

### v0.6.0 – Extended GPU Support
- Support for all remaining variations (~20 variations)
- Optimized preview rendering on GPU
- Multi-GPU support

### v0.7.0 – Advanced Features
- Real-time GPU parameter adjustment
- Interactive preview with mouse/keyboard controls
- GPU memory management improvements

### v1.0.0 – Stable Release
- Full feature parity with original Apophysis
- Comprehensive performance benchmarks
- Production-ready stability

---

## Critical Path Dependencies

```
Phase 0 → Phase 1 → Phase 2 → Phase 3 → Phase 4 → Phase 5 → Phase 6 → Phase 7
  (3d)     (4d)      (8d)      (5d)      (4d)      (4d)      (4d)     (3d)
                                                                      --------
                                                                      ~35 days
```

**Critical Path:** Repository investigation → GPU backend → progressive rendering → validation → release

---

## Risk Assessment

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|-----------|
| DirectCompute unavailable on test GPU | High | Low | Test on multiple GPU vendors; fallback to CPU |
| Shader compilation failures | High | Medium | Comprehensive shader testing; error handling |
| Precision/accuracy issues with GPU atomics | Medium | Medium | Extensive validation; fallback for precision-critical renders |
| Performance worse than expected | Medium | Low | Profile and optimize; documented benchmarks |
| Delphi build environment unavailable | High | High | Use community Delphi or investigate alternatives |
| Variation incompleteness | Medium | Medium | Explicit compatibility matrix; fallback strategy |

---

## Success Metrics

By project completion:

1. **Functionality:** GPU progressive rendering with Pause/Resume/Stop working correctly
2. **Quality:** 90%+ pixel-level compatibility with CPU renderer across regression tests
3. **Performance:** 10-50x speed improvement on GPU vs. CPU (varies by hardware/complexity)
4. **Stability:** No crashes, memory leaks, or GPU resource leaks
5. **Usability:** Smooth preview updates (1-2 FPS minimum) during rendering
6. **Release:** Downloadable Windows package via GitHub Actions
7. **Documentation:** Complete ROADMAP.md, STATUS.md, ARCHITECTURE.md, COMPATIBILITY.md, BENCHMARKS.md

---

## Assumptions

1. Delphi XE compiler available (or compatible equivalent)
2. Windows development environment
3. DirectX 11 SDK available
4. Test GPUs available for validation (NVIDIA/AMD/Intel)
5. GitHub Actions Windows runner available
6. GitHub repository write access

---

## Notes

- This roadmap is subject to change based on Phase 0 findings
- Each phase includes testing and documentation before proceeding
- CPU renderer remains available throughout development
- GPU code is optional and can be disabled via configuration
- All milestones include commit checkpoints
