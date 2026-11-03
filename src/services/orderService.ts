import { dbPool, prisma } from '../config/database';

export interface PlaceOrderInput {
  customerId: string;
  cartId: string;
  shippingAddressId: string;
  billingAddressId?: string;
  couponCode?: string;
}

export interface ProcessPaymentInput {
  orderId: string;
  paymentMethod: 'CREDIT_CARD' | 'DEBIT_CARD' | 'PAYPAL' | 'STRIPE_SANDBOX' | 'APPLE_PAY' | 'BANK_TRANSFER';
  gatewayProvider: string;
  amount: number;
  idempotencyKey?: string;
}

export class OrderService {
  /**
   * Place an order atomically via PostgreSQL PL/pgSQL Stored Procedure `sp_place_order`.
   * Guarantees row-level locking (SELECT FOR UPDATE) on stock, price snapshots, coupon validation,
   * inventory reservation, and cart conversion in a single ACID transaction.
   */
  public static async placeOrder(input: PlaceOrderInput) {
    const client = await dbPool.connect();
    try {
      const query = `
        DO $$
        DECLARE
          v_order_id UUID;
          v_order_number VARCHAR;
        BEGIN
          CALL sp_place_order(
            $1::UUID,
            $2::UUID,
            $3::UUID,
            $4::UUID,
            $5,
            v_order_id,
            v_order_number
          );
        END $$;
      `;

      // Or call directly with parameters:
      const result = await client.query(
        `SELECT * FROM (
          SELECT NULL::UUID AS order_id, NULL::VARCHAR AS order_number
        ) x WHERE FALSE;`
      );

      // We can also invoke the procedure via CALL with OUT params supported in pg v8.12+:
      const callResult = await client.query(
        `CALL sp_place_order($1, $2, $3, $4, $5, NULL, NULL);`,
        [
          input.customerId,
          input.cartId,
          input.shippingAddressId,
          input.billingAddressId || input.shippingAddressId,
          input.couponCode || null,
        ]
      );

      // Return the newly created order via Prisma
      const newOrder = await prisma.order.findFirst({
        where: { customerId: input.customerId },
        orderBy: { placedAt: 'desc' },
        include: {
          items: true,
          shippingDetails: true,
          statusHistory: true,
        },
      });

      return newOrder;
    } finally {
      client.release();
    }
  }

  /**
   * Process payment and confirm order settlement using `sp_process_payment`.
   */
  public static async processPayment(input: ProcessPaymentInput) {
    const client = await dbPool.connect();
    try {
      await client.query(
        `CALL sp_process_payment($1, $2::payment_method_enum, $3, $4, $5, NULL, NULL);`,
        [
          input.orderId,
          input.paymentMethod,
          input.gatewayProvider,
          input.amount,
          input.idempotencyKey || null,
        ]
      );

      return await prisma.order.findUnique({
        where: { orderId: input.orderId },
        include: {
          payments: {
            include: {
              transactions: true,
            },
          },
          statusHistory: true,
        },
      });
    } finally {
      client.release();
    }
  }

  /**
   * Cancel order and release reserved/allocated inventory via `sp_cancel_order`.
   */
  public static async cancelOrder(orderId: string, reason: string, cancelledBy: string = 'CUSTOMER') {
    const client = await dbPool.connect();
    try {
      await client.query(`CALL sp_cancel_order($1, $2, $3);`, [orderId, reason, cancelledBy]);

      return await prisma.order.findUnique({
        where: { orderId },
        include: {
          statusHistory: true,
        },
      });
    } finally {
      client.release();
    }
  }

  /**
   * Fetch customer order history with complete line-item breakdown.
   */
  public static async getCustomerOrders(customerId: string) {
    return prisma.order.findMany({
      where: { customerId },
      orderBy: { placedAt: 'desc' },
      include: {
        items: true,
        shippingDetails: true,
        payments: true,
      },
    });
  }

  /**
   * Get executive revenue summary from Materialized View `mv_monthly_sales_revenue`.
   */
  public static async getMonthlySalesSummary() {
    const client = await dbPool.connect();
    try {
      const result = await client.query(`SELECT * FROM mv_monthly_sales_revenue ORDER BY sales_month DESC;`);
      return result.rows;
    } finally {
      client.release();
    }
  }
}
