const isDeploy = process.env.DEPLOY_ENV === 'production';

export default {
  title: 'Jefferson Lab Base Scientific Container',
  url: isDeploy ? 'https://pages.jlab.org' : 'http://localhost:3000',
  baseUrl: isDeploy ? '/scicomp/software/jlab-container-docs/' : '/',
  
  favicon: 'img/favicon.ico', // optional, can comment out
  organizationName: 'SciComp', // GitHub/GitLab org name (optional)
  projectName: 'jlab-container-docs', // Repo name (optional)

  presets: [
    [
      'classic',
      {
        docs: {
          sidebarPath: require.resolve('./sidebars.js'),
        },
        blog: false, // We disabled blog
        theme: {
          customCss: require.resolve('./src/css/custom.css'),
        },
      },
    ],
  ],
  themeConfig: {
    navbar: {
      title: 'Container Documentation on Jefferson Lab Infrastructure',
      logo: {
        alt: 'JLab Container Logo',
        src: '/img/JSA_SuraCompany_ColorLogo.svg',      // used in light mode
        srcDark: '/img/JSA_SuraCompany_ColorLogo.svg',   // used in dark mode
      },
      items: [
        {
          type: 'doc',
          docId: 'intro',
          position: 'left',
          label: 'Docs',
        },
        // You can add more nav items later if needed
      ],
    },
  },  
};
