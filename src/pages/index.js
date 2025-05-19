import React from 'react';
import Layout from '@theme/Layout';
import useDocusaurusContext from '@docusaurus/useDocusaurusContext';

export default function Home() {
  const { siteConfig } = useDocusaurusContext();
  return (
    <Layout
      title={siteConfig.title}
      description={siteConfig.tagline || 'Container Documentation on Jefferson Lab Infrastructure'}
      wrapperClassName="docs-wrapper"
    >
      <main className="container margin-vert--lg">
        <div className="row">
          <div className="col col--3">
            {/* Sidebar will automatically appear here if wrapperClassName is docs-wrapper */}
          </div>
          <div className="col col--9">
            <h1>Welcome to the JLab Container Documentation</h1>
            <p>Use the Docs tab or sidebar to learn about running containers on Jefferson Lab interactive and batch farm nodes.</p>
          </div>
        </div>
      </main>
    </Layout>
  );
}
