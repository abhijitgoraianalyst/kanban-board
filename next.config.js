/** @type {import('next').NextConfig} */
const nextConfig = {
  // Output mode handled automatically by Vercel for dynamic apps

  // Image optimization enabled by default
  images: {
    unoptimized: false,
  },

  // Disable trailing slashes for cleaner URLs
  trailingSlash: false,

  // Configure ESLint to run during build
  eslint: {
    // Warning: This allows production builds to successfully complete even if
    // your project has ESLint errors.
    ignoreDuringBuilds: true,
    dirs: ['app', 'components', 'lib', 'types'],
  },

  // TypeScript config
  typescript: {
    // Set to true to skip type checking during build (not recommended for production)
    ignoreBuildErrors: false,
  },
}

module.exports = nextConfig
