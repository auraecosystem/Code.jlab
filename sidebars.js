// @ts-check

/**
 * Manually ordered sidebar for JLab container docs
 * @type {import('@docusaurus/plugin-content-docs').SidebarsConfig}
 */
const sidebars = {
  tutorialSidebar: [
    {
      type: 'category',
      label: 'Background Information',
      collapsed: false,
      items: [
        'background/why-containers',
        'background/docker-podman-destinction',
        'background/container-components',
        'background/container-registries',
        'background/container-engine-storage',
        'background/volumes-and-data',
        'background/scientific-code',
        'background/summary-from-here',
      ],
    },
    {
      type: 'category',
      label: 'Getting Started',
      collapsed: true,
      items: [
        'getting_started/config-setup',
        'getting_started/push-pull-run',
        'getting_started/interact-entrypoint',
        'getting_started/mounts-volumes',
        'getting_started/logging-debug',
        'getting_started/build-dockerfile',
      ],
    },
    {
      type: 'category',
      label: 'Local Development',
      collapsed: true,
      items: [
        'local_development/docker-macos',
        'local_development/docker-win-wsl2',
      ],
    },
    {
      type: 'category',
      label: 'Tips and FAQs',
      collapsed: true,
      items: [
        'tips_faq/container-infra-trips',
      ],
    },
  ],
};

export default sidebars;
