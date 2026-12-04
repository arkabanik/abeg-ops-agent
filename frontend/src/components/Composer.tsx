import { Up } from "./icons";

export default function Composer({
  value,
  onChange,
  onSubmit,
  disabled,
  error,
}: {
  value: string;
  onChange: (v: string) => void;
  onSubmit: () => void;
  disabled?: boolean;
  error?: string;
}) {
  return (
    <form
      className="composer"
      data-enter
      onSubmit={(e) => {
        e.preventDefault();
        onSubmit();
      }}
    >
      <textarea
        rows={2}
        value={value}
        maxLength={2000}
        placeholder="Ask Anything..."
        aria-label="Ask a question"
        onChange={(e) => onChange(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === "Enter" && !e.shiftKey) {
            e.preventDefault();
            onSubmit();
          }
        }}
      />
      {error && (
        <p role="alert" className="text-sm text-red-400 m-0">
          {error}
        </p>
      )}
      <div className="controls">
        <button type="submit" className="sendbtn" aria-label="Send" disabled={disabled || !value.trim()}>
          <Up />
        </button>
      </div>
    </form>
  );
}
