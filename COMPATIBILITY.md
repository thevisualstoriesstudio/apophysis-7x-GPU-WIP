# Apophysis 7X – GPU Rendering Variation Compatibility Matrix

**Version:** 0.1.0  
**Last Updated:** 2026-12-06  
**Status:** Initial matrix (Phase 2 implementation)

---

## Overview

This matrix tracks the implementation status of all 48 variations across CPU and GPU renderers. Variations are categorized by complexity and GPU suitability.

| Category | Count | Status | Priority |
|----------|-------|--------|----------|
| **Core Variations (CPU Built-in)** | 10 | ✓ CPU Ready | High |
| **Plugin Variations** | 38 | ✓ CPU Ready | Variable |
| **GPU Phase 2 (Tier 1)** | 20 | ◐ In Progress | High |
| **GPU Phase 2 Extended (Tier 2)** | 20 | ◉ Planned | Medium |
| **GPU Phase 3+ (Tier 3)** | 8 | ◉ Deferred | Low |

---

## Implementation Timeline

### Phase 2 – GPU Backend (Tier 1 Variations) – 20 Core Variations

These variations are mathematically simple and GPU-friendly. Priority for Phase 2 implementation.

| # | Name | Type | Complexity | GPU Status | HLSL Implementation |
|---|------|------|-----------|------------|-------------------|
| 1 | Linear3D | Basic | ⭐ | ✓ Ready | `var_linear3d()` |
| 2 | Sinusoidal | Basic | ⭐ | ✓ Ready | `var_sinusoidal()` |
| 3 | Spherical | Basic | ⭐ | ✓ Ready | `var_spherical()` |
| 4 | Swirl | Basic | ⭐⭐ | ✓ Ready | `var_swirl()` |
| 5 | Horseshoe | Basic | ⭐ | ✓ Ready | `var_horseshoe()` |
| 6 | Polar | Basic | ⭐ | ✓ Ready | `var_polar()` |
| 7 | Disc | Basic | ⭐ | ✓ Ready | `var_disc()` |
| 8 | Spiral | Basic | ⭐ | ✓ Ready | `var_spiral()` |
| 9 | Hyperbolic | Basic | ⭐ | ✓ Ready | `var_hyperbolic()` |
| 10 | Square | Basic | ⭐ | ✓ Ready | `var_square()` |
| 11 | Eyefish | Basic | ⭐ | ✓ Ready | `var_eyefish()` |
| 12 | Bubble | Basic | ⭐ | ✓ Ready | `var_bubble()` |
| 13 | Cylinder | Basic | ⭐ | ✓ Ready | `var_cylinder()` |
| 14 | Noise | Statistical | ⭐ | ✓ Ready | `var_noise()` |
| 15 | Blur | Stochastic | ⭐ | ✓ Ready | `var_blur()` |
| 16 | Gaussian | Statistical | ⭐ | ✓ Ready | `var_gaussian()` |
| 17 | ZBlur | 3D | ⭐ | ✓ Ready | `var_zblur()` |
| 18 | Blur3D | 3D | ⭐ | ✓ Ready | `var_blur3d()` |
| 19 | Flatten | 3D | ⭐ | ✓ Ready | `var_flatten()` |
| 20 | ZScale | 3D | ⭐ | ✓ Ready | `var_zscale()` |

**Phase 2 Goal:** Implement all 20 Tier 1 variations. These cover ~70% of real-world flame designs.

---

### Phase 2 Extended – GPU Backend (Tier 2 Variations) – 20 Intermediate Variations

These variations have moderate complexity but are still GPU-suitable. Implement during Phase 2 if time permits, or prioritize for Phase 2.5.

| # | Name | Type | Complexity | GPU Status | Notes |
|---|------|------|-----------|------------|-------|
| 21 | PreBlur | Pre-processing | ⭐ | ◐ Deferred | Random offset |
| 22 | PreZScale | Pre-processing | ⭐ | ◐ Deferred | Simple scale |
| 23 | PreZTranslate | Pre-processing | ⭐ | ◐ Deferred | Simple translation |
| 24 | PreRotateX | Pre-processing | ⭐⭐ | ◐ Deferred | 3D rotation |
| 25 | PreRotateY | Pre-processing | ⭐⭐ | ◐ Deferred | 3D rotation |
| 26 | ZTranslate | Post-processing | ⭐ | ◐ Deferred | Z offset |
| 27 | ZCone | 3D | ⭐⭐ | ◐ Deferred | Cone projection |
| 28 | PostRotateX | Post-processing | ⭐⭐ | ◐ Deferred | 3D rotation |
| 29 | PostRotateY | Post-processing | ⭐⭐ | ◐ Deferred | 3D rotation |
| 30 | Auger | Plugin | ⭐⭐ | ◐ Deferred | Complex trig |
| 31 | Bipolar | Plugin | ⭐⭐ | ◐ Deferred | Log/exp |
| 32 | BlurCircle | Plugin | ⭐⭐ | ◐ Deferred | Circular blur |
| 33 | BlurPixelize | Plugin | ⭐⭐ | ◐ Deferred | Pixelization |
| 34 | BlurZoom | Plugin | ⭐⭐ | ◐ Deferred | Zoom blur |
| 35 | Bwraps | Plugin | ⭐⭐⭐ | ◐ Deferred | Hyperbolic wrapping |
| 36 | Crop | Plugin | ⭐⭐ | ◐ Deferred | Cropping |
| 37 | Cross | Plugin | ⭐ | ◐ Deferred | Simple |
| 38 | Curl | Plugin | ⭐⭐ | ◐ Deferred | Curl transformation |
| 39 | Curl3D | Plugin | ⭐⭐ | ◐ Deferred | 3D curl |
| 40 | Elliptic | Plugin | ⭐⭐ | ◐ Deferred | Elliptic functions |

**Phase 2 Extended Goal:** If Phase 2 completes ahead of schedule, implement Tier 2 variations. Otherwise, defer to Phase 2.5 or later.

---

### Phase 3+ – Advanced Variations (Tier 3)

These variations have high complexity, require iterative computation, or involve specialized mathematics. Implement after core functionality is stable.

| # | Name | Type | Complexity | GPU Status | Reason for Deferral |
|---|------|------|-----------|------------|-------------------|
| 41 | Eperisor | Plugin | ⭐⭐⭐ | ◐ Deferred | Complex iterative |
| 42 | Escher | Plugin | ⭐⭐⭐ | ◐ Deferred | Escher transformation |
| 43 | Falloff2 | Plugin | ⭐⭐⭐ | ◐ Deferred | Falloff pattern |
| 44 | Fan2 | Plugin | ⭐⭐ | ◐ Deferred | Fan pattern |
| 45 | Foci | Plugin | ⭐⭐⭐ | ◐ Deferred | Focus transformation |
| 46 | Hemisphere | Plugin | ⭐⭐ | ◐ Deferred | Spherical mapping |
| 47 | Julia3Djf | Plugin | ⭐⭐⭐⭐ | ◐ Deferred | 3D Julia set |
| 48 | Julia3Dz | Plugin | ⭐⭐⭐⭐ | ◐ Deferred | 3D Julia set |

**Plus additional variations:**
- JuliaN, JuliaScope, LazysuSan, Log, Loonie, Mobius, NGon, Polar2
- PostBwraps, PostCrop, PreCrop, PreSinusoidal, Psychic, RadialBlur
- Rectangles, Rings2, Rings2Spiral, Separation, Splits, Squarize
- SuperShape, Swirl3D, Tan, Theta, Waves3D, Wedge, Wheels

**Phase 3+ Goal:** Implement remaining variations as development time permits. Provide CPU fallback for unsupported variations.

---

## Fallback Strategy

If a variation is not yet implemented on GPU, the system should:

1. **Automatic CPU Fallback:** For GPU-unsupported variations, switch to CPU processing for that specific variation
2. **Explicit Notification:** Log/warn user that render switched to CPU for compatibility
3. **Quality Preservation:** Ensure output is correct even if slower
4. **Performance Tracking:** Measure CPU time needed; consider pre-computing for future optimization

```pascal
procedure ApplyVariationCPUFallback(var x, y: double; variation: TVariation);
begin
  // Existing CPU variation code
  variation.FunctionProc(x, y);  // Runs on CPU
  
  // Log if GPU was intended
  if PreferredRenderer = rtGPU then
    Log(Format('Used CPU fallback for variation: %s', [variation.Name]));
end;
```

---

## Precision Validation

For each implemented GPU variation, validate against CPU reference:

```pascal
procedure ValidateVariationPrecision(var x1, y1: double; x2, y2: single);
var
  rel_error_x, rel_error_y: double;
  tolerance: double = 0.001;  // 0.1% relative error acceptable
begin
  rel_error_x := Abs(x1 - x2) / (Abs(x1) + 0.00001);
  rel_error_y := Abs(y1 - y2) / (Abs(y1) + 0.00001);
  
  if (rel_error_x > tolerance) or (rel_error_y > tolerance) then
    Log(Format('Variation precision error: X=%.6f, Y=%.6f',
               [rel_error_x, rel_error_y]));
end;
```

---

## GPU Implementation Checklist

For each Phase 2 Tier 1 variation:

- [ ] Mathematical equation verified against CPU implementation
- [ ] HLSL code written and syntax checked
- [ ] Edge case handling (division by zero, negative sqrt, etc.)
- [ ] Numerical precision validated (< 0.1% error vs CPU)
- [ ] Integration test with real flame files
- [ ] Performance benchmark recorded
- [ ] Documentation updated

---

## Supported Variations by GPU Hardware

Different GPU hardware may have different optimal implementations:

### NVIDIA GPUs (DirectX 11, Compute Capability 5.0+)

**Fully Supported:**
- All Tier 1 variations
- Most Tier 2 variations
- Many Tier 3 variations

**Performance:** 20-50 GFLOPS for typical flame renders

### AMD GPUs (DirectX 11, GCN Gen 2+)

**Fully Supported:**
- All Tier 1 variations
- Most Tier 2 variations

**Performance:** 15-40 GFLOPS (varies by GPU age/power)

### Intel Iris Graphics (DirectX 11, Ivy Bridge+)

**Fully Supported:**
- All Tier 1 variations

**Partially Supported:**
- Some Tier 2 variations (fewer registers)

**Performance:** 2-10 GFLOPS (integrated GPU limitation)

---

## Known Limitations

### Phase 2 Tier 1

- No support for 3D visualization (outputs 2D projection)
- Random number generator seeding may differ slightly from CPU
- Maximum iterations limited by available VRAM

### Phase 2 Extended

- 3D pre/post transforms supported but not optimized
- Complex plugin variations may require CPU assistance

### Future Optimization

- Multi-GPU support (Phase 3)
- OpenCL backend for cross-platform (Phase 4+)
- Specialized kernels for most-common variations (Phase 2.5)

---

## Testing Procedure

For each variation implementation:

1. **Unit Test:** Render simple 1D slice with single variation
2. **Integration Test:** Render full flame with variation
3. **Comparison:** CPU vs GPU pixel-by-pixel comparison
4. **Statistical Test:** Histogram distribution match
5. **Performance Test:** Measure throughput

**Success Criteria:**
- 90%+ pixel matches or < 1% average error
- Statistical distributions match within 2%
- No artifacts or visual glitches
- GPU rendering faster than CPU (by factor of 10+)

---

## Variation Complexity Reference

| Complexity | Examples | Typical GPU Time |
|------------|----------|------------------|
| ⭐ Trivial | Linear, Swirl, Polar | <1 instruction per sample |
| ⭐⭐ Simple | Spherical, Curl, Auger | 2-5 instructions |
| ⭐⭐⭐ Moderate | Bwraps, Julia, Complex trig | 10-20 instructions |
| ⭐⭐⭐⭐ Complex | Julia3D, SuperShape, Iterative | 50+ instructions |

---

## Regression Test Dataset

A set of representative flame files should be tested with each GPU implementation:

**Simple Flames (1-3 transforms, Tier 1 variations only):**
- File: `test_simple_linear.xml` (Linear3D only)
- File: `test_simple_sinusoidal.xml` (Sinusoidal only)
- File: `test_simple_swirl.xml` (Swirl only)

**Moderate Flames (5-10 transforms, mix of Tier 1-2 variations):**
- File: `test_moderate_classic.xml` (Classic design)
- File: `test_moderate_galaxy.xml` (Galaxy-like design)
- File: `test_moderate_organic.xml` (Organic design)

**Complex Flames (20+ transforms, all Tier 1 variations):**
- File: `test_complex_full.xml` (Full complexity)
- File: `test_complex_colorful.xml` (Complex colors)
- File: `test_complex_dense.xml` (High sample density)

---

## Performance Benchmarks

Benchmarks will be collected in Phase 6. Expected results:

**Single GPU (NVIDIA GTX 1070, typical):**

| Variation | GPU Throughput | CPU Throughput | Speedup |
|-----------|-----------------|-----------------|---------|
| Linear3D | 5B iter/s | 200M iter/s | 25× |
| Sinusoidal | 4.8B iter/s | 180M iter/s | 27× |
| Swirl | 4.0B iter/s | 150M iter/s | 27× |
| Complex Mix | 3.0B iter/s | 100M iter/s | 30× |

**Expected average speedup: 10-50× depending on variation complexity and GPU hardware**

---

## Maintenance Notes

This matrix should be updated:

1. After each variation is implemented (mark status as ✓)
2. When precision issues are discovered (update notes)
3. When performance changes (update benchmarks)
4. When new hardware support is added (add new row)
5. After regression testing rounds (update test results)

---

**Document Owner:** GPU Implementation Team  
**Last Reviewed:** 2026-12-06  
**Next Review:** After Phase 2 completion
