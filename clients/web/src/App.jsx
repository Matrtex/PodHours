import { createContext, useContext } from 'react';
import AmbientLayers from './components/AmbientLayers';
import SiteHeader from './components/SiteHeader';
import ImportView from './components/ImportView';
import ReportView from './components/ReportView';
import CatalogView from './components/CatalogView';
import ToolsView from './components/ToolsView';
import LeaderboardView from './components/LeaderboardView';
import DownloadsView from './components/DownloadsView';
import CatalogDialogs from './components/CatalogDialogs';
import ReportUtilityDialogs from './components/ReportUtilityDialogs';
import SiteFooter, { APP_VERSION } from './components/SiteFooter';
import { useWorkbenchEngine } from './hooks/useWorkbenchEngine';

const WorkbenchContext = createContext({ ready: false, version: APP_VERSION, assetBase: '/assets' });

export function useWorkbench() {
  return useContext(WorkbenchContext);
}

// PodHours React 根组件：完整保持原有语义 DOM、class 与 13 份 CSS 样式零变动
export default function App({ assetBase = '/assets' }) {
  const ready = useWorkbenchEngine(assetBase);

  return (
    <WorkbenchContext.Provider value={{ ready, version: APP_VERSION, assetBase }}>
      <AmbientLayers />
      <SiteHeader assetBase={assetBase} />
      <main id="main" tabIndex={-1}>
        <ImportView />
        <ReportView />
        <CatalogView />
        <ToolsView />
        <LeaderboardView />
        <DownloadsView assetBase={assetBase} />
      </main>
      <CatalogDialogs />
      <ReportUtilityDialogs />
      <SiteFooter assetBase={assetBase} />
    </WorkbenchContext.Provider>
  );
}
