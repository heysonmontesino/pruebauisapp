import type { ReactNode } from "react";
import "../../styles/theme.css";
import "../layout/layout.css";

type MainLayoutProps = {
  sidebar?: ReactNode;
  children: ReactNode;
};

export default function MainLayout({ sidebar, children }: MainLayoutProps) {
  return (
    <div className="layout-shell">
      {sidebar}
      <div className="layout-content">{children}</div>
    </div>
  );
}

