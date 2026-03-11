import 'dart:math';

import 'package:turf/components/loading_progress_indicator.dart';
import 'package:turf/screens/admin/1overview/dashboard_controller.dart';
import 'package:turf/screens/admin/1overview/dashboard_templates.dart';
import 'package:turf/screens/routes/admin_menu_list.dart';
import 'package:turf/theme/app_text_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

//grid line painter for bar chart
class GridLinePainter extends CustomPainter {
  final double interval;
  final double maximum;
  final Color lineColor;
  final double strokeWidth;

  GridLinePainter({
    required this.interval,
    required this.maximum,
    this.lineColor = Colors.grey,
    this.strokeWidth = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    // Calculate how many grid lines we need
    final int lineCount = (maximum / interval).ceil() + 1;

    // Draw horizontal grid lines
    for (int i = 0; i < lineCount; i++) {
      final y = size.height - (i * interval * size.height / maximum);

      // Only draw if within bounds
      if (y >= 0 && y <= size.height) {
        // Use dashed lines for better visual appeal
        final dashWidth = 4.0;
        final dashSpace = 3.0;
        double startX = 0;

        while (startX < size.width) {
          canvas.drawLine(
            Offset(startX, y),
            Offset(startX + dashWidth, y),
            paint,
          );
          startX += dashWidth + dashSpace;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    double totalWidth = MediaQuery.of(context).size.width;
    final DashboardController controller = Get.put(DashboardController());

    return Scaffold(
      drawer: totalWidth < 800
          ? const Drawer(
              width: 250,
              child: AdminMenuList(),
            )
          : null,
      appBar: AppBar(
        title: const Text("Dashboard"),
      ),
      body: Obx(() {
        return controller.isLoading.value
            ? const LoadingProgressIndicator()
            : SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainer,
                      borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12.0))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Metric Cards Section (existing responsive code)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          bool showFourInRow = constraints.maxWidth > 800;

                          if (showFourInRow) {
                            // 4 cards in one row
                            return Row(
                              children: [
                                Expanded(
                                  child: _buildMetricCard(
                                    'Total Turfs',
                                    controller.totalTurfs.value.toString(),
                                    '+38.56%',
                                    '',
                                    Icons.sports_soccer,
                                    Colors.pink.shade100,
                                    Colors.pink,
                                    true,
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: _buildMetricCard(
                                    'Total Users',
                                    controller.totalUsers.value.toString(),
                                    '+37.56%',
                                    '',
                                    Icons.people,
                                    Colors.purple.shade100,
                                    Colors.purple,
                                    true,
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: _buildMetricCard(
                                    'Total Revenue',
                                    controller.currentMonthRevenue.value
                                        .toString(),
                                    '+33.56%',
                                    'Last 30 days',
                                    Icons.people,
                                    Colors.grey.shade100,
                                    Colors.grey.shade600,
                                    true,
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: _buildMetricCard(
                                    'Tickets',
                                    controller.totalTickets.value.toString(),
                                    '-32.54%',
                                    '',
                                    Icons.subscriptions,
                                    Colors.purple.shade100,
                                    Colors.purple,
                                    false,
                                  ),
                                ),
                              ],
                            );
                          } else {
                            // 2 cards per row
                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildMetricCard(
                                        'Total Turfs',
                                        controller.totalTurfs.value.toString(),
                                        '+38.56%',
                                        '',
                                        Icons.sports_soccer,
                                        Colors.pink.shade100,
                                        Colors.pink,
                                        true,
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      child: _buildMetricCard(
                                        'Total Users',
                                        controller.totalUsers.value.toString(),
                                        '+37.56%',
                                        '',
                                        Icons.people,
                                        Colors.purple.shade100,
                                        Colors.purple,
                                        true,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildMetricCard(
                                        'Total Revenue',
                                        controller.currentMonthRevenue.value
                                            .toString(),
                                        '+33.56%',
                                        'Last 30 days',
                                        Icons.currency_rupee,
                                        Colors.grey.shade100,
                                        Colors.grey.shade600,
                                        true,
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      child: _buildMetricCard(
                                        'Tickets',
                                        controller.totalTickets.value
                                            .toString(),
                                        '-32.54%',
                                        '',
                                        Icons.book_online,
                                        Colors.purple.shade100,
                                        Colors.purple,
                                        false,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 30),

                      // Charts Section - Now Responsive
                      LayoutBuilder(
                        builder: (context, constraints) {
                          bool isMobile = constraints.maxWidth < 600;

                          if (isMobile) {
                            // Mobile: Charts in column
                            return Column(
                              children: [
                                _buildChartCard(
                                  'Sales',
                                  _buildBarChart(),
                                ),
                                const SizedBox(height: 20),
                                _buildChartCard(
                                  'Turf Registrations',
                                  _buildLineChart(controller),
                                ),
                              ],
                            );
                          } else {
                            // Desktop: Charts in row
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: _buildChartCard(
                                    'Sales',
                                    _buildBarChart(),
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  flex: 2,
                                  child: _buildChartCard(
                                    'Turf Registrations',
                                    _buildLineChart(controller),
                                  ),
                                ),
                              ],
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 30),

                      // Tables Section - Now Responsive
                      LayoutBuilder(
                        builder: (context, constraints) {
                          bool isMobile = constraints.maxWidth < 800;

                          if (isMobile) {
                            // Mobile: Tables in column
                            return Column(
                              children: [
                                _buildTableCard(
                                  'Latest Registrations',
                                  _buildRegistrationsTable(controller),
                                ),
                                const SizedBox(height: 20),
                                _buildTableCard(
                                  'Latest Transactions',
                                  _buildTransactionsTable(controller),
                                ),
                              ],
                            );
                          } else {
                            // Desktop: Tables in row
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildTableCard(
                                    'Latest Registrations',
                                    _buildRegistrationsTable(controller),
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: _buildTableCard(
                                    'Latest Transactions',
                                    _buildTransactionsTable(controller),
                                  ),
                                ),
                              ],
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
      }),
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    String change,
    String period,
    IconData icon,
    Color iconBgColor,
    Color iconColor,
    bool isPositive,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const Spacer(),
              Text(period,
                  style: CustomTextStyle.bodyMedium(context).copyWith(
                    color: Colors.grey.shade600,
                  )),
            ],
          ),
          const SizedBox(height: 12),
          Text(title,
              style: CustomTextStyle.bodyMedium(context).copyWith(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.bold,
              )),
          const SizedBox(height: 8),
          Text(value,
              style: CustomTextStyle.titleLarge(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              )),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                isPositive ? Icons.trending_up : Icons.trending_down,
                color: isPositive ? Colors.green : Colors.red,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                change,
                style: CustomTextStyle.titleSmall(context).copyWith(
                  color: isPositive ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(String title, Widget chart) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: CustomTextStyle.titleLarge(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 250,
                  maxHeight: 300,
                ),
                child: chart,
              ),
            ],
          ),
        );
      },
    );
  }

// Helper method for consistent currency formatting
  String _formatCurrency(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    } else {
      return value.toStringAsFixed(0);
    }
  }

  Widget _buildBarChart() {
    final DashboardController controller = Get.find<DashboardController>();
    final ScrollController scrollController = ScrollController();

    return Obx(() {
      if (controller.monthlyRevenueData.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }

      // Filter out negative values and convert to ChartData
      final List<ChartData> barData = controller.monthlyRevenueData
          .where(
              (monthData) => (monthData['total_paid'] as num).toDouble() >= 0)
          .map((monthData) => ChartData(
                monthData['month_abbr'] as String,
                (monthData['total_paid'] as num).toDouble(),
              ))
          .toList();

      return LayoutBuilder(
        builder: (context, constraints) {
          // Get screen dimensions
          final screenWidth = constraints.maxWidth;
          final isSmallScreen = screenWidth < 600;
          final isMediumScreen = screenWidth >= 600 && screenWidth < 1024;

          // Responsive values based on screen size
          final double minBarWidth =
              isSmallScreen ? 40.0 : (isMediumScreen ? 50.0 : 60.0);
          final double barSpacing = isSmallScreen ? 20.0 : 25.0;
          final double cardPadding = isSmallScreen ? 12.0 : 16.0;
          final double titleFontSize = isSmallScreen ? 14.0 : 16.0;
          final double labelFontSize =
              isSmallScreen ? 9.0 : (isMediumScreen ? 11.0 : 12.0);
          final double chartHeight =
              isSmallScreen ? 220.0 : (isMediumScreen ? 250.0 : 280.0);

          final totalBars = barData.length.toDouble();

          // Y-axis width (fixed area)
          final double yAxisWidth = isSmallScreen ? 45.0 : 55.0;

          // Calculate total required width for scrollable area (excluding Y-axis)
          final requiredWidth =
              (totalBars * minBarWidth) + ((totalBars - 1) * barSpacing);

          return Container(
            width: double.infinity,
            child: Card(
              elevation: 2,
              margin: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 8.0 : 12.0,
                vertical: 8.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Monthly Revenue',
                      style: TextStyle(
                        fontSize: titleFontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: isSmallScreen ? 12 : 16),
                    SizedBox(
                      height: chartHeight,
                      child: Stack(
                        children: [
                          // Grid lines layer (behind everything)
                          Positioned.fill(
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: yAxisWidth,
                                bottom: isSmallScreen ? 28.0 : 32.0,
                                top: 8.0,
                              ),
                              child: CustomPaint(
                                painter: GridLinePainter(
                                  interval: _calculateInterval(barData),
                                  maximum: _calculateMaximum(barData),
                                  lineColor: Colors.grey.shade200,
                                ),
                              ),
                            ),
                          ),
                          // Main chart with fixed Y-axis
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Fixed Y-axis area
                              SizedBox(
                                width: yAxisWidth,
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    top: 8.0,
                                    bottom: isSmallScreen ? 28.0 : 32.0,
                                  ),
                                  child: _buildYAxisLabels(
                                    barData,
                                    chartHeight - (isSmallScreen ? 36.0 : 40.0),
                                    labelFontSize,
                                  ),
                                ),
                              ),
                              // Scrollable chart area
                              Expanded(
                                child: Scrollbar(
                                  controller: scrollController,
                                  thumbVisibility: true,
                                  thickness: isSmallScreen ? 4.0 : 6.0,
                                  radius: const Radius.circular(10),
                                  child: SingleChildScrollView(
                                    controller: scrollController,
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    child: Container(
                                      width: requiredWidth,
                                      padding: EdgeInsets.only(
                                        right: isSmallScreen ? 8.0 : 12.0,
                                      ),
                                      child: SfCartesianChart(
                                        plotAreaBorderWidth: 0,
                                        primaryXAxis: CategoryAxis(
                                          axisLine: const AxisLine(width: 0),
                                          majorTickLines:
                                              const MajorTickLines(size: 0),
                                          labelStyle: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: labelFontSize,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        primaryYAxis: NumericAxis(
                                          isVisible: false,
                                          minimum: 0,
                                          maximum: _calculateMaximum(barData),
                                          interval: _calculateInterval(barData),
                                        ),
                                        series: <CartesianSeries<ChartData,
                                            String>>[
                                          ColumnSeries<ChartData, String>(
                                            dataSource: barData,
                                            xValueMapper: (ChartData data, _) =>
                                                data.month,
                                            yValueMapper: (ChartData data, _) =>
                                                data.value,
                                            color: const Color(0xFF6366F1),
                                            width: 0.6,
                                            borderRadius: BorderRadius.only(
                                              topLeft: Radius.circular(
                                                  isSmallScreen ? 3 : 4),
                                              topRight: Radius.circular(
                                                  isSmallScreen ? 3 : 4),
                                            ),
                                          ),
                                        ],
                                        tooltipBehavior: TooltipBehavior(
                                          enable: true,
                                          builder: (dynamic data,
                                              dynamic point,
                                              dynamic series,
                                              int pointIndex,
                                              int seriesIndex) {
                                            return Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withOpacity(0.1),
                                                    blurRadius: 4,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                                border: Border.all(
                                                    color:
                                                        Colors.grey.shade300),
                                              ),
                                              child: Text(
                                                '${data.month}: ₹${_formatCurrency(data.value)}',
                                                style: TextStyle(
                                                  fontSize:
                                                      isSmallScreen ? 11 : 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                            );
                                          },
                                          // Fallback format
                                          format: 'point.x: ₹point.y',
                                          textStyle: TextStyle(
                                              fontSize:
                                                  isSmallScreen ? 11 : 12),
                                          borderWidth: 1,
                                          borderColor: Colors.grey.shade300,
                                          elevation: 2,
                                          canShowMarker:
                                              false, // We're using custom builder
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }

// Enhanced helper function to calculate appropriate interval for Y-axis
  double _calculateInterval(List<ChartData> data) {
    if (data.isEmpty) return 10000;

    final maxValue = data.map((d) => d.value).reduce((a, b) => a > b ? a : b);

    // Handle very small values
    if (maxValue <= 0) return 1000;

    // Calculate appropriate interval based on the magnitude of maxValue
    final double magnitude = (log(maxValue) / ln10).floorToDouble();
    final double power = pow(10, magnitude).toDouble();
    final double normalized = maxValue / power;

    double interval;

    if (normalized <= 2) {
      interval = 0.5 * power;
    } else if (normalized <= 5) {
      interval = 1 * power;
    } else {
      interval = 2 * power;
    }

    // Ensure interval is at least 1000 for currency values
    if (interval < 1000 && maxValue > 1000) {
      interval = 1000;
    }

    return interval;
  }

// Enhanced helper function to calculate maximum Y-axis value
  double _calculateMaximum(List<ChartData> data) {
    if (data.isEmpty) return 50000;

    final maxValue = data.map((d) => d.value).reduce((a, b) => a > b ? a : b);

    // Handle zero or very small values
    if (maxValue <= 0) return 10000;

    final interval = _calculateInterval(data);

    // Round up to the next interval with some padding
    double maximum = ((maxValue / interval).ceil() * interval);

    // Add one more interval if maxValue is very close to the calculated maximum
    if (maxValue > maximum * 0.9) {
      maximum += interval;
    }

    // Ensure minimum range for better visualization
    if (maximum < maxValue * 1.1) {
      maximum = maxValue * 1.1;
    }

    return maximum;
  }

  Widget _buildYAxisLabels(
      List<ChartData> data, double height, double fontSize) {
    final maximum = _calculateMaximum(data);
    final interval = _calculateInterval(data);
    final numberOfIntervals = (maximum / interval).ceil();

    // Calculate the actual height available for each label
    final double labelHeight = height / (numberOfIntervals + 1);

    return SizedBox(
      height: height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(numberOfIntervals + 1, (index) {
          final value = maximum - (index * interval);

          // Format the value appropriately
          String formattedValue;
          if (value >= 1000000) {
            formattedValue = '₹${(value / 1000000).toStringAsFixed(1)}M';
          } else if (value >= 1000) {
            formattedValue = '₹${(value / 1000).toStringAsFixed(0)}K';
          } else {
            formattedValue = '₹${value.toInt()}';
          }

          return SizedBox(
            height: labelHeight,
            child: Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Text(
                  formattedValue,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLineChart(DashboardController controller) {
    final ScrollController scrollController = ScrollController();

    return Obx(() {
      // Show loading indicator while data is being fetched
      if (controller.isLoading.value) {
        return const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF6366F1),
          ),
        );
      }

      final List<DashboardChartData> lineData =
          List<DashboardChartData>.from(controller.turfChartData);

      if (lineData.isEmpty) {
        return const Center(child: Text('No data available'));
      }

      return LayoutBuilder(
        builder: (context, constraints) {
          // Get screen dimensions
          final screenWidth = constraints.maxWidth;
          final isSmallScreen = screenWidth < 600;
          final isMediumScreen = screenWidth >= 600 && screenWidth < 1024;

          // Responsive values based on screen size
          final double minPointWidth =
              isSmallScreen ? 50.0 : (isMediumScreen ? 60.0 : 70.0);
          final double pointSpacing = isSmallScreen ? 25.0 : 30.0;
          final double cardPadding = isSmallScreen ? 12.0 : 16.0;
          final double titleFontSize = isSmallScreen ? 14.0 : 16.0;
          final double labelFontSize =
              isSmallScreen ? 9.0 : (isMediumScreen ? 11.0 : 12.0);
          final double chartHeight =
              isSmallScreen ? 220.0 : (isMediumScreen ? 250.0 : 280.0);

          final totalPoints = lineData.length.toDouble();

          // Y-axis width (fixed area)
          final double yAxisWidth = isSmallScreen ? 45.0 : 55.0;

          // Calculate total required width for scrollable area
          final requiredWidth = (totalPoints * minPointWidth) +
              ((totalPoints - 1) * pointSpacing);

          return Container(
            width: double.infinity,
            child: Card(
              elevation: 2,
              margin: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 8.0 : 12.0,
                vertical: 8.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Turf Registration',
                      style: TextStyle(
                        fontSize: titleFontSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: isSmallScreen ? 12 : 16),
                    SizedBox(
                      height: chartHeight,
                      child: Stack(
                        children: [
                          // Grid lines layer (behind everything)
                          Positioned.fill(
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: yAxisWidth,
                                bottom: isSmallScreen ? 28.0 : 32.0,
                                top: 8.0,
                              ),
                              child: CustomPaint(
                                painter: GridLinePainter(
                                  interval: _calculateLineInterval(lineData),
                                  maximum: _calculateLineMaximum(lineData),
                                  lineColor: Colors.grey.shade200,
                                ),
                              ),
                            ),
                          ),
                          // Main chart with fixed Y-axis
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Fixed Y-axis area
                              SizedBox(
                                width: yAxisWidth,
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    top: 8.0,
                                    bottom: isSmallScreen ? 28.0 : 32.0,
                                  ),
                                  child: _buildLineYAxisLabels(
                                    lineData,
                                    chartHeight - (isSmallScreen ? 36.0 : 40.0),
                                    labelFontSize,
                                  ),
                                ),
                              ),
                              // Scrollable chart area
                              Expanded(
                                child: Scrollbar(
                                  controller: scrollController,
                                  thumbVisibility: true,
                                  thickness: isSmallScreen ? 4.0 : 6.0,
                                  radius: const Radius.circular(10),
                                  child: SingleChildScrollView(
                                    controller: scrollController,
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    child: Container(
                                      width: requiredWidth,
                                      padding: EdgeInsets.only(
                                        right: isSmallScreen ? 8.0 : 12.0,
                                      ),
                                      child: SfCartesianChart(
                                        plotAreaBorderWidth: 0,
                                        primaryXAxis: CategoryAxis(
                                          axisLine: const AxisLine(width: 0),
                                          majorTickLines:
                                              const MajorTickLines(size: 0),
                                          labelStyle: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: labelFontSize,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        primaryYAxis: NumericAxis(
                                          isVisible: false,
                                          minimum: 0,
                                          maximum:
                                              _calculateLineMaximum(lineData),
                                          interval:
                                              _calculateLineInterval(lineData),
                                        ),
                                        series: <CartesianSeries<
                                            DashboardChartData, String>>[
                                          LineSeries<DashboardChartData,
                                              String>(
                                            dataSource: lineData,
                                            xValueMapper:
                                                (DashboardChartData data, _) =>
                                                    data.month,
                                            yValueMapper:
                                                (DashboardChartData data, _) =>
                                                    data.value,
                                            name: 'Turf Registration',
                                            color: Colors.orange,
                                            width: isSmallScreen ? 2.5 : 3,
                                            markerSettings: MarkerSettings(
                                              isVisible: true,
                                              shape: DataMarkerType.circle,
                                              width: isSmallScreen ? 5 : 6,
                                              height: isSmallScreen ? 5 : 6,
                                              borderWidth: 2,
                                              borderColor: Colors.white,
                                              color: Colors.orange,
                                            ),
                                          ),
                                        ],
                                        tooltipBehavior: TooltipBehavior(
                                          enable: true,
                                          format:
                                              'point.x: point.y registrations',
                                          textStyle: TextStyle(
                                              fontSize:
                                                  isSmallScreen ? 11 : 12),
                                          borderWidth: 1,
                                          borderColor: Colors.grey.shade300,
                                          elevation: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }

// Helper function to calculate appropriate interval for Line chart Y-axis
  double _calculateLineInterval(List<DashboardChartData> data) {
    if (data.isEmpty) return 10;

    final maxValue = data.map((d) => d.value).reduce((a, b) => a > b ? a : b);

    // Determine interval based on max value
    if (maxValue <= 50) {
      return 10; // 10 intervals
    } else if (maxValue <= 100) {
      return 20; // 20 intervals
    } else if (maxValue <= 500) {
      return 50; // 50 intervals
    } else if (maxValue <= 1000) {
      return 100; // 100 intervals
    } else if (maxValue <= 5000) {
      return 500; // 500 intervals
    } else if (maxValue <= 10000) {
      return 1000; // 1k intervals
    } else if (maxValue <= 50000) {
      return 10000; // 10k intervals
    } else if (maxValue <= 100000) {
      return 20000; // 20k intervals
    } else {
      return 50000; // 50k intervals
    }
  }

// Helper function to calculate maximum Y-axis value for Line chart
  double _calculateLineMaximum(List<DashboardChartData> data) {
    if (data.isEmpty) return 50;

    final maxValue = data.map((d) => d.value).reduce((a, b) => a > b ? a : b);
    final interval = _calculateLineInterval(data);

    // Round up to the next interval
    return ((maxValue / interval).ceil() + 1) * interval;
  }

// Fixed Y-axis labels for Line chart
  Widget _buildLineYAxisLabels(
      List<DashboardChartData> data, double height, double fontSize) {
    final maximum = _calculateLineMaximum(data);
    final interval = _calculateLineInterval(data);
    final numberOfIntervals = (maximum / interval).ceil();

    // Calculate the actual height available for each label
    final double labelHeight = height / (numberOfIntervals + 1);

    final format = NumberFormat.compact();

    return SizedBox(
      height: height,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(numberOfIntervals + 1, (index) {
          final value = maximum - (index * interval);
          return SizedBox(
            height: labelHeight,
            child: Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Text(
                  format.format(value),
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTableCard(String title, Widget table) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: CustomTextStyle.titleLarge(context).copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              )),
          const SizedBox(height: 20),
          table,
        ],
      ),
    );
  }

  Widget _buildRegistrationsTable(DashboardController controller) {
    return Obx(() {
      // Single, clear check for loading/empty state
      if (controller.latestRegisteredTurfs.isEmpty) {
        return const Center(
          child: LoadingProgressIndicator(),
        );
      }

      final turfs = controller.latestRegisteredTurfs;

      return LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final isSmallScreen = screenWidth < 600;

          // Responsive values
          final avatarRadius = isSmallScreen ? 14.0 : 16.0;
          final horizontalSpacing = isSmallScreen ? 8.0 : 12.0;
          final verticalPadding = isSmallScreen ? 12.0 : 16.0;

          return Card(
            elevation: 2,
            margin: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 8.0 : 12.0,
              vertical: 8.0,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: EdgeInsets.all(isSmallScreen ? 12.0 : 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Latest Registrations',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 14.0 : 16.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 12 : 16),
                  // Make the list scrollable if needed
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: isSmallScreen ? 300 : 400,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: turfs.length,
                      separatorBuilder: (context, index) => Divider(
                        height: verticalPadding * 2,
                        color: Colors.grey.shade200,
                      ),
                      itemBuilder: (context, index) {
                        final reg = turfs[index];
                        return Row(
                          children: [
                            CircleAvatar(
                              radius: avatarRadius,
                              backgroundColor: Colors.grey.shade200,
                              backgroundImage: (reg.userProfileUrl.isNotEmpty)
                                  ? NetworkImage(reg.userProfileUrl)
                                      as ImageProvider<Object>?
                                  : null,
                              child: (reg.userProfileUrl.isEmpty)
                                  ? Text(
                                      reg.userName.isNotEmpty
                                          ? reg.userName[0].toUpperCase()
                                          : '?',
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontWeight: FontWeight.bold,
                                        fontSize: isSmallScreen ? 12 : 14,
                                      ),
                                    )
                                  : null,
                            ),
                            SizedBox(width: horizontalSpacing),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    reg.userName,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.bold,
                                      fontSize: isSmallScreen ? 13 : 14,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    _formatTimestamp(reg.createdAt),
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: isSmallScreen ? 11 : 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }

  Widget _buildTransactionsTable(DashboardController controller) {
    return Obx(() {
      if (controller.latestSubscriptionTransactions.isEmpty) {
        return const Center(
          child: LoadingProgressIndicator(),
        );
      }

      final transactions = controller.latestSubscriptionTransactions;

      return LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final isSmallScreen = screenWidth < 600;

          // Responsive values
          final horizontalSpacing = isSmallScreen ? 8.0 : 12.0;
          final verticalPadding = isSmallScreen ? 12.0 : 16.0;

          return Card(
            elevation: 2,
            margin: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 8.0 : 12.0,
              vertical: 8.0,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: EdgeInsets.all(isSmallScreen ? 12.0 : 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Latest Transactions',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 14.0 : 16.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 12 : 16),
                  // Header row for better organization
                  if (!isSmallScreen)
                    Padding(
                      padding: EdgeInsets.only(bottom: verticalPadding),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              'Package',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Price',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 80,
                            child: Text(
                              'Status',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Make the list scrollable if needed
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: isSmallScreen ? 300 : 400,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: transactions.length,
                      separatorBuilder: (context, index) => Divider(
                        height: verticalPadding * 2,
                        color: Colors.grey.shade200,
                      ),
                      itemBuilder: (context, index) {
                        final trans = transactions[index];

                        // Small screen layout (stacked)
                        if (isSmallScreen) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      trans.package,
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 3,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      trans.userName,
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 11,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    '₹${trans.price}',
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        }

                        // Medium and large screen layout (row)
                        return Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    trans.package,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    trans.userName,
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: horizontalSpacing),
                            Expanded(
                              child: Text(
                                '₹${trans.price}',
                                style: TextStyle(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isSmallScreen ? 6 : 8,
                                vertical: isSmallScreen ? 3 : 4,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    });
  }

// Helper function to format timestamp
  String _formatTimestamp(Timestamp timestamp) {
    DateTime dateTime = timestamp.toDate();
    return "${dateTime.day}/${dateTime.month}/${dateTime.year}";
  }
}
