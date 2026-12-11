import React from "react";

export const PageHeader = ({
  title,
  subtitle,
  actions,
  action,
  className = "",
}) => {
  const headerActions = actions || action;

  return (
    <div className={`flex flex-row items-center justify-between gap-3 mb-6 ${className}`}>
      <div className="space-y-1 min-w-0">
        <h1 className="text-xl sm:text-2xl lg:text-3xl font-bold tracking-tight text-foreground truncate font-sans">
          {title}
        </h1>
        {subtitle && (
          <p className="text-xs sm:text-sm text-muted-foreground font-normal max-w-3xl leading-relaxed">
            {subtitle}
          </p>
        )}
      </div>

      {headerActions && (
        <div className="flex items-center gap-2.5 shrink-0 self-start sm:self-center">
          {headerActions}
        </div>
      )}
    </div>
  );
};

export default PageHeader;
