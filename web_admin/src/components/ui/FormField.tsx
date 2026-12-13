import { useId } from 'react'
import type { InputHTMLAttributes, TextareaHTMLAttributes } from 'react'
type Common = { label: string; error?: string; helper?: string }
type Props = Common &
  (
    | ({ multiline: true } & TextareaHTMLAttributes<HTMLTextAreaElement>)
    | ({ multiline?: false } & InputHTMLAttributes<HTMLInputElement>)
  )
export function FormField(props: Props) {
  const generated = useId(),
    id = props.id || generated,
    description = props.error
      ? `${id}-error`
      : props.helper
        ? `${id}-helper`
        : undefined
  let control
  if (props.multiline) {
    const {
      label: _label,
      error: _error,
      helper: _helper,
      multiline: _multiline,
      ...input
    } = props
    control = (
      <textarea
        {...input}
        id={id}
        aria-invalid={!!props.error}
        aria-describedby={description}
      />
    )
  } else {
    const {
      label: _label,
      error: _error,
      helper: _helper,
      multiline: _multiline,
      ...input
    } = props
    control = (
      <input
        {...input}
        id={id}
        aria-invalid={!!props.error}
        aria-describedby={description}
      />
    )
  }
  return (
    <div className="form-field">
      <label htmlFor={id}>{props.label}</label>
      {control}
      {props.error ? (
        <p id={description} className="field-error" role="alert">
          {props.error}
        </p>
      ) : props.helper ? (
        <small id={description}>{props.helper}</small>
      ) : null}
    </div>
  )
}
