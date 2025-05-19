// @ts-check

/**
 * Manually ordered sidebar for JLab container docs
 * @type {import('@docusaurus/plugin-content-docs').SidebarsConfig}
 */
const sidebars = {
  tutorialSidebar: [
    'intro',
    {
      type: 'category',
      label: 'Getting Started with Containers',
      collapsed: false,
      items: [
        'build-user-container',
        'mounting-directories',
      ],
    },
    {
      type: 'category',
      label: 'Using Docker on Personal Systems',
      collapsed: false,
      items: [
        'docker-macos',
        'docker-win-wsl2',
      ],
    },
    {
      type: 'category',
      label: 'Shared Infrastructure Tips',
      collapsed: false,
      items: [
        'container-infra-trips',
      ],
    },
  ],
};

export default sidebars;
