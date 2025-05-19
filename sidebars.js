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
        'background/scientific-code',
        'background/summary-from-here',
      ],
    },
    {
      type: 'category',
      label: 'Getting Started with Containers',
      collapsed: true,
      items: [
        'build-user-container',
        'mounting-directories',
      ],
    },
    {
      type: 'category',
      label: 'Using Docker on Personal Systems',
      collapsed: true,
      items: [
        'docker-macos',
        'docker-win-wsl2',
      ],
    },
    {
      type: 'category',
      label: 'Shared Infrastructure Tips',
      collapsed: true,
      items: [
        'container-infra-trips',
      ],
    },
  ],
};

export default sidebars;
