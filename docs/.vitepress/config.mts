import { defineConfig } from 'vitepress'

export default defineConfig({
  title: 'Headless Music Player',
  description: 'Play music on a headless Raspberry Pi or Linux PC and control it from any browser.',
  cleanUrls: true,
  lastUpdated: true,
  ignoreDeadLinks: [/SECURITY$/],

  head: [
    ['link', { rel: 'icon', type: 'image/svg+xml', href: '/logo.svg' }],
  ],

  themeConfig: {
    logo: '/logo.svg',

    nav: [
      { text: 'Getting Started', link: '/getting-started' },
      { text: 'Deployment', link: '/deployment' },
      { text: 'API', link: '/api' },
      {
        text: 'Project',
        items: [
          { text: 'Architecture & Design', link: '/DESIGN' },
          { text: 'GitHub Releases', link: 'https://github.com/SiddheshNan/headless-music-player/releases' },
        ],
      },
    ],

    sidebar: [
      {
        text: 'Introduction',
        items: [
          { text: 'Getting Started', link: '/getting-started' },
          { text: 'User Guide', link: '/user-guide' },
        ],
      },
      {
        text: 'Self-Hosting',
        items: [
          { text: 'Docker & GHCR Deployment', link: '/deployment' },
          { text: 'Configuration & Data', link: '/configuration' },
        ],
      },
      {
        text: 'Reference',
        items: [
          { text: 'HTTP & JSON API', link: '/api' },
          { text: 'Architecture & Design', link: '/DESIGN' },
        ],
      },
    ],

    socialLinks: [
      { icon: 'github', link: 'https://github.com/SiddheshNan/headless-music-player' },
    ],

    search: {
      provider: 'local',
    },

    editLink: {
      pattern: 'https://github.com/SiddheshNan/headless-music-player/edit/dev/docs/:path',
      text: 'Edit this page on GitHub',
    },

    footer: {
      message: 'Released under the MIT License.',
      copyright: 'Copyright © SiddheshNan',
    },
  },
})
