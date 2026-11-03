import { dbPool, prisma } from '../config/database';

export interface RestockInput {
  variantId: string;
  warehouseId: string;
  quantity: number;
  supplierId: string;
  notes?: string;
}

export class InventoryService {
  /**
   * Check real-time available stock using PostgreSQL PL/pgSQL function `fn_check_variant_available_stock`.
   */
  public static async getAvailableStock(variantId: string, warehouseId?: string): Promise<number> {
    const client = await dbPool.connect();
    try {
      const result = await client.query(
        `SELECT fn_check_variant_available_stock($1, $2) AS available_stock;`,
        [variantId, warehouseId || null]
      );
      return parseInt(result.rows[0].available_stock, 10);
    } finally {
      client.release();
    }
  }

  /**
   * Replenish inventory in a specific warehouse using `sp_restock_inventory`.
   */
  public static async restockInventory(input: RestockInput) {
    const client = await dbPool.connect();
    try {
      await client.query(
        `CALL sp_restock_inventory($1, $2, $3, $4, $5);`,
        [
          input.variantId,
          input.warehouseId,
          input.quantity,
          input.supplierId,
          input.notes || 'Purchase Order Restock',
        ]
      );

      return prisma.inventory.findUnique({
        where: {
          unq_variant_warehouse: {
            productVariantId: input.variantId,
            warehouseId: input.warehouseId,
          },
        },
        include: {
          variant: true,
          warehouse: true,
        },
      });
    } finally {
      client.release();
    }
  }

  /**
   * Fetch active low-stock alerts from view `v_low_stock_alerts`.
   */
  public static async getLowStockAlerts() {
    const client = await dbPool.connect();
    try {
      const result = await client.query(`SELECT * FROM v_low_stock_alerts;`);
      return result.rows;
    } finally {
      client.release();
    }
  }
}
