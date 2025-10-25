import z from "zod";
const cellValueSchema = z.enum(["X", "O", ""]);
export type CellValue = z.infer<typeof cellValueSchema>;
export { cellValueSchema };
