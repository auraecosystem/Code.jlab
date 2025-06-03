import React, { useEffect } from 'react';
import { useHistory } from '@docusaurus/router';

export default function Home() {
  const history = useHistory();

  useEffect(() => {
    history.replace('/docs/background/why-containers');
  }, [history]);

  return null; // or a loading spinner
}
