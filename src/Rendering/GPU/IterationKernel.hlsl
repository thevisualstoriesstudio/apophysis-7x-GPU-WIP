// Apophysis 7X - Fractal Flame Iteration Kernel
// HLSL Compute Shader (Direct3D 11 Compute Shader Model 5.0)
//
// This shader performs the core fractal flame iteration algorithm:
// 1. Random transform selection (by weight)
// 2. Apply pre-transform (affine)
// 3. Apply variations
// 4. Apply post-transform (affine)
// 5. Apply final transform
// 6. Accumulate to histogram

// Accumulation scale factor for fixed-point color atomics
#define ACCUM_SCALE 65536u    // 16-bit color × 16-bit count
#define INV_ACCUM_SCALE (1.0f / 65536.0f)

// Random number generator seed constants (LCG parameters)
#define RAND_A 1664525u
#define RAND_C 1013904223u
#define RAND_MAX 0xFFFFFFFFu

// GPU Bucket structure (matches CPU TBucket)
struct Bucket {
  uint red;
  uint green;
  uint blue;
  uint count;
};

// Transform structure for GPU
struct Transform {
  float c[6];           // Pre-affine coefficients (3x2 matrix row-major)
  float p[6];           // Post-affine coefficients
  float density;
  float color;
  float color2;
  uint variation_mask;
  uint padding;
};

// Constant buffer (updated per render)
cbuffer RenderParams : register(b0) {
  float camX0, camY0;        // Camera bottom-left corner
  float camW, camH;          // Camera width and height
  float bws, bhs;            // Bucket scales
  float cosa, sina;          // Rotation coefficients (cos(angle), sin(angle))
  
  uint num_transforms;       // Number of transforms
  uint num_buckets_x;        // Histogram width
  uint num_buckets_y;        // Histogram height
  uint random_seed;          // Per-frame random seed
  
  uint iterations_per_thread; // Iterations to compute per thread
  uint accum_scale;          // Accumulation scale factor
  uint frame;                // Frame number for seeding
  uint padding;              // Reserved
};

// Transform lookup (read-only)
StructuredBuffer<Transform> transforms : register(t0);

// Color gradient (256-entry 1D texture)
// Each entry is normalized [0..1] RGBA
Texture1D<float4> colormap : register(t1);

// Cumulative transform weights (precomputed probability table)
StructuredBuffer<float> transform_weights : register(t2);

// Output histogram (read-write)
RWStructuredBuffer<Bucket> output_buckets : register(u0);

// ==================== Random Number Generation ====================

uint lcg_next(inout uint seed) {
  seed = seed * RAND_A + RAND_C;
  return seed;
}

float rand_uniform(inout uint seed) {
  return float(lcg_next(seed) >> 8) / 16777215.0f;
}

float rand_gauss(inout uint seed) {
  // Box-Muller transform
  float u1 = rand_uniform(seed);
  float u2 = rand_uniform(seed);
  if (u1 < 0.0001f) u1 = 0.0001f;  // Avoid log(0)
  return sqrt(-2.0f * log(u1)) * cos(2.0f * 3.14159265f * u2);
}

// ==================== Affine Transformations ====================

void apply_affine(inout float x, inout float y, const float c[6]) {
  float nx = c[0] * x + c[1] * y + c[3];
  float ny = c[2] * x + c[4] * y + c[4];
  x = nx;
  y = ny;
}

// ==================== Variations ====================

// Linear3D - Identity-like
void var_linear3d(inout float x, inout float y, inout float z, 
                  float weight, inout uint seed) {
  // x' = weight * x, y' = weight * y, z' = weight * z
  x *= weight;
  y *= weight;
  z *= weight;
}

// Sinusoidal - Basic sine wave
void var_sinusoidal(inout float x, inout float y, 
                    float weight, inout uint seed) {
  x = weight * sin(x);
  y = weight * sin(y);
}

// Spherical - Normalize to unit sphere
void var_spherical(inout float x, inout float y, 
                   float weight, inout uint seed) {
  float r2 = x * x + y * y;
  if (r2 > 0.0001f) {
    float scale = weight / r2;
    x *= scale;
    y *= scale;
  }
}

// Swirl - Spiral transformation
void var_swirl(inout float x, inout float y, 
               float weight, inout uint seed) {
  float r2 = x * x + y * y;
  if (r2 > 0.0001f) {
    float angle = atan2(y, x);
    float r = sqrt(r2);
    float c = cos(r2);
    float s = sin(r2);
    x = weight * (c * cos(angle) - s * sin(angle));
    y = weight * (c * sin(angle) + s * cos(angle));
  }
}

// Polar - Polar to rectangular
void var_polar(inout float x, inout float y, 
               float weight, inout uint seed) {
  float angle = atan2(y, x) / 3.14159265f;
  float r = sqrt(x * x + y * y);
  x = weight * angle;
  y = weight * (r - 1.0f);
}

// Horseshoe - Crease transformation
void var_horseshoe(inout float x, inout float y, 
                   float weight, inout uint seed) {
  float r = sqrt(x * x + y * y);
  if (r > 0.0001f) {
    x = weight * (x - y) * (x + y) / r;
    y = weight * 2.0f * x * y / r;
  }
}

// Hyperbolic
void var_hyperbolic(inout float x, inout float y, 
                    float weight, inout uint seed) {
  float r = sqrt(x * x + y * y);
  float angle = atan2(y, x);
  if (r > 0.0001f) {
    x = weight * sinh(angle) / r;
    y = weight * cosh(angle) * angle;
  }
}

// Square - Square transformation
void var_square(inout float x, inout float y, 
                float weight, inout uint seed) {
  x = weight * (x * x - y * y);
  y = weight * 2.0f * x * y;
}

// Disc - Polar to disc (PSV modification)
void var_disc(inout float x, inout float y, 
              float weight, inout uint seed) {
  float r = sqrt(x * x + y * y);
  float angle = atan2(y, x) / 3.14159265f;
  if (r > 0.0001f) {
    angle = angle * 3.14159265f / r;
  }
  x = weight * angle * sin(r * 3.14159265f);
  y = weight * angle * cos(r * 3.14159265f);
}

// Spiral
void var_spiral(inout float x, inout float y, 
                float weight, inout uint seed) {
  float r = sqrt(x * x + y * y);
  float angle = atan2(y, x);
  if (r > 0.0001f) {
    x = weight * (cos(angle) + sin(r)) / r;
    y = weight * (sin(angle) - cos(r)) / r;
  }
}

// Gaussian - Gaussian random distribution
void var_gaussian(inout float x, inout float y, 
                  float weight, inout uint seed) {
  x = weight * rand_gauss(seed);
  y = weight * rand_gauss(seed);
}

// Noise - Random offset
void var_noise(inout float x, inout float y, 
               float weight, inout uint seed) {
  x += weight * (rand_uniform(seed) - 0.5f);
  y += weight * (rand_uniform(seed) - 0.5f);
}

// Blur - Random blur
void var_blur(inout float x, inout float y, 
              float weight, inout uint seed) {
  float angle = 2.0f * 3.14159265f * rand_uniform(seed);
  float r = weight * rand_uniform(seed);
  x += r * cos(angle);
  y += r * sin(angle);
}

// Generic variation application dispatcher
// In a real implementation, this would use a switch or lookup table
void apply_variations(inout float x, inout float y, inout float z,
                      const Transform t, inout uint seed) {
  // Apply active variations based on variation_mask
  // This is simplified - full implementation would have all 48+ variations
  
  if (t.variation_mask & 0x01) var_linear3d(x, y, z, 1.0f, seed);
  if (t.variation_mask & 0x02) var_sinusoidal(x, y, 1.0f, seed);
  if (t.variation_mask & 0x04) var_spherical(x, y, 1.0f, seed);
  if (t.variation_mask & 0x08) var_swirl(x, y, 1.0f, seed);
  if (t.variation_mask & 0x10) var_polar(x, y, 1.0f, seed);
  if (t.variation_mask & 0x20) var_horseshoe(x, y, 1.0f, seed);
  if (t.variation_mask & 0x40) var_hyperbolic(x, y, 1.0f, seed);
  if (t.variation_mask & 0x80) var_square(x, y, 1.0f, seed);
  
  // Can extend with more variations...
}

// ==================== Main Computation Kernel ====================

[numthreads(256, 1, 1)]
void main(uint3 dtid : SV_DispatchThreadID) {
  uint thread_id = dtid.x;
  
  // Initialize random seed per thread
  uint seed = random_seed ^ thread_id ^ (frame * 12345u);
  
  // Initial point (random in unit square)
  float x = rand_uniform(seed) * 2.0f - 1.0f;
  float y = rand_uniform(seed) * 2.0f - 1.0f;
  float z = 0.0f;
  float color = rand_uniform(seed);
  
  // Warm-up iterations (discard transient behavior)
  for (uint i = 0; i < 20; i++) {
    uint t_idx = min((uint)(rand_uniform(seed) * num_transforms), num_transforms - 1);
    Transform t = transforms[t_idx];
    
    // Apply pre-affine
    float tx = t.c[0] * x + t.c[1] * y + t.c[3];
    float ty = t.c[2] * x + t.c[4] * y + t.c[5];
    x = tx;
    y = ty;
    
    // Apply variations
    apply_variations(x, y, z, t, seed);
    
    // Apply post-affine
    tx = t.p[0] * x + t.p[1] * y + t.p[3];
    ty = t.p[2] * x + t.p[4] * y + t.p[5];
    x = tx;
    y = ty;
    
    color = (color + t.color) * 0.5f;
  }
  
  // Main iteration loop
  for (uint iter = 0; iter < iterations_per_thread; iter++) {
    // Select transform by weight
    uint t_idx = min((uint)(rand_uniform(seed) * num_transforms), num_transforms - 1);
    Transform t = transforms[t_idx];
    
    // Update color
    color = frac(color + t.color);
    
    // Apply pre-affine
    float tx = t.c[0] * x + t.c[1] * y + t.c[3];
    float ty = t.c[2] * x + t.c[4] * y + t.c[5];
    x = tx;
    y = ty;
    
    // Apply variations
    apply_variations(x, y, z, t, seed);
    
    // Apply post-affine
    tx = t.p[0] * x + t.p[1] * y + t.p[3];
    ty = t.p[2] * x + t.p[4] * y + t.p[5];
    x = tx;
    y = ty;
    
    // Map to bucket coordinates
    float bucket_x = (x - camX0) / bws;
    float bucket_y = (y - camY0) / bhs;
    
    // Apply rotation
    float rotated_x = bucket_x * cosa - bucket_y * sina;
    float rotated_y = bucket_x * sina + bucket_y * cosa;
    
    uint bx = uint(rotated_x + 0.5f);
    uint by = uint(rotated_y + 0.5f);
    
    // Check bounds and accumulate
    if (bx < num_buckets_x && by < num_buckets_y) {
      uint bucket_idx = by * num_buckets_x + bx;
      
      // Sample color from gradient
      float4 color_sample = colormap.SampleLevel(0, frac(color), 0);
      
      // Convert to fixed-point and accumulate
      uint r_acc = uint(color_sample.r * accum_scale);
      uint g_acc = uint(color_sample.g * accum_scale);
      uint b_acc = uint(color_sample.b * accum_scale);
      
      // Atomic operations on histogram
      InterlockedAdd(output_buckets[bucket_idx].red, r_acc);
      InterlockedAdd(output_buckets[bucket_idx].green, g_acc);
      InterlockedAdd(output_buckets[bucket_idx].blue, b_acc);
      InterlockedAdd(output_buckets[bucket_idx].count, 1u);
    }
  }
}
