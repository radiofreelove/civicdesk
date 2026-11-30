declare module "json-logic-js" {
  export function apply(
    rules: Record<string, unknown>,
    data?: Record<string, unknown>
  ): unknown;
  const jsonLogic: {
    apply: typeof apply;
  };
  export default jsonLogic;
}
