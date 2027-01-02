import { useId, type ReactNode } from 'react';

export interface TableColumn<T> {
  key: string;
  header: string;
  isRowHeader?: boolean;
  render: (row: T) => ReactNode;
}

interface DataTableProps<T> {
  caption: string;
  columns: TableColumn<T>[];
  rows: T[];
  rowKey: (row: T) => string;
}

/**
 * Semantic responsive table following Modern Web Guidance:
 * - scrollable `role="region"` wrapper with `tabIndex={0}` and `aria-labelledby`
 * - sticky column & row headers
 * - stacked card layout under `@container (width < 600px)` via `data-label`
 */
export function DataTable<T>({
  caption,
  columns,
  rows,
  rowKey,
}: DataTableProps<T>) {
  const captionId = useId();
  return (
    <div
      tabIndex={0}
      role="region"
      aria-labelledby={captionId}
      className="cy-table-wrapper"
    >
      <table className="cy-table">
        <caption id={captionId} className="cy-sr-only">
          {caption}
        </caption>
        <thead>
          <tr>
            {columns.map((col) => (
              <th key={col.key} scope="col">
                {col.header}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr key={rowKey(row)}>
              {columns.map((col) =>
                col.isRowHeader ? (
                  <th key={col.key} scope="row">
                    {col.render(row)}
                  </th>
                ) : (
                  <td key={col.key} data-label={col.header}>
                    {col.render(row)}
                  </td>
                ),
              )}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
