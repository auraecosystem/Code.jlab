import React, { useEffect } from 'react';
import { useHistory } from '@docusaurus/router';
import useBaseUrl from '@docusaurus/useBaseUrl';

export default function Home() {
  const history = useHistory();
  const target = useBaseUrl('/docs/background/why-containers');

  useEffect(() => {
    history.replace(target);
  }, [history, target]);

  return null;
}
