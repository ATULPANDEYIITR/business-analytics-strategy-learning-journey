import java.time.Instant;
import java.util.ArrayList;
import java.util.Collections;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

public class MarketingStrategyAnalytics {

    enum Channel {
        SEARCH, SOCIAL, EMAIL, DISPLAY, AFFILIATE
    }

    enum CampaignStatus {
        ACTIVE, PAUSED, COMPLETED
    }

    enum Decision {
        ELIGIBLE_FOR_SCALING,
        REVIEW_OR_OPTIMIZE
    }

    enum ReviewReason {
        INACTIVE_CAMPAIGN,
        INSUFFICIENT_IMPRESSIONS,
        LOW_ROAS,
        HIGH_CPA,
        LOW_CONVERSION_RATE
    }

    record Campaign(
        String id,
        String name,
        Channel channel,
        double budget,
        double spend,
        long impressions,
        long clicks,
        long conversions,
        double revenue,
        CampaignStatus status
    ) {
        Campaign {
            if (id == null || id.isBlank()) {
                throw new IllegalArgumentException("Campaign ID required");
            }

            if (name == null || name.isBlank()) {
                throw new IllegalArgumentException("Campaign name required");
            }

            if (channel == null || status == null) {
                throw new IllegalArgumentException("Invalid campaign type");
            }

            if (!Double.isFinite(budget) ||
                !Double.isFinite(spend) ||
                !Double.isFinite(revenue)) {
                throw new IllegalArgumentException(
                    "Financial values must be finite"
                );
            }

            if (budget <= 0 || spend < 0 ||
                spend > budget || revenue < 0) {
                throw new IllegalArgumentException(
                    "Invalid financial values"
                );
            }

            if (impressions < 0 || clicks < 0 || conversions < 0 ||
                clicks > impressions || conversions > clicks) {
                throw new IllegalArgumentException(
                    "Invalid marketing funnel counts"
                );
            }
        }

        double ctr() {
            return impressions == 0 ? 0 :
                (double) clicks / impressions;
        }

        double conversionRate() {
            return clicks == 0 ? 0 :
                (double) conversions / clicks;
        }

        double cpc() {
            return clicks == 0 ? 0 : spend / clicks;
        }

        double cpa() {
            return conversions == 0 ? 0 :
                spend / conversions;
        }

        double roas() {
            return spend == 0 ? 0 : revenue / spend;
        }

        double roi() {
            return spend == 0 ? 0 :
                (revenue - spend) / spend;
        }
    }

    record MarketingPolicy(
        double minimumRoas,
        double maximumCpa,
        double minimumConversionRate,
        long minimumImpressions,
        int minimumCampaignApprovals
    ) {
        MarketingPolicy {
            if (!Double.isFinite(minimumRoas) ||
                minimumRoas < 0 ||
                !Double.isFinite(maximumCpa) ||
                maximumCpa <= 0 ||
                minimumConversionRate < 0 ||
                minimumConversionRate > 1 ||
                minimumImpressions < 0 ||
                minimumCampaignApprovals < 0) {
                throw new IllegalArgumentException(
                    "Invalid marketing policy"
                );
            }
        }
    }

    record CampaignEvaluation(
        String campaignId,
        Decision decision,
        List<ReviewReason> reasons
    ) {
        CampaignEvaluation {
            reasons = List.copyOf(reasons);
        }
    }

    record ChannelMetrics(
        Channel channel,
        int campaignCount,
        double spend,
        double revenue,
        long impressions,
        long clicks,
        long conversions
    ) {
        double ctr() {
            return impressions == 0 ? 0 :
                (double) clicks / impressions;
        }

        double conversionRate() {
            return clicks == 0 ? 0 :
                (double) conversions / clicks;
        }

        double cpa() {
            return conversions == 0 ? 0 :
                spend / conversions;
        }

        double roas() {
            return spend == 0 ? 0 : revenue / spend;
        }
    }

    interface CampaignRepository {
        void save(Campaign campaign);
        Campaign findById(String id);
        List<Campaign> findAll();
    }

    static class InMemoryCampaignRepository
        implements CampaignRepository {

        private final Map<String, Campaign> campaigns =
            new HashMap<>();

        @Override
        public void save(Campaign campaign) {
            if (campaigns.putIfAbsent(campaign.id(), campaign) != null) {
                throw new IllegalArgumentException(
                    "Duplicate campaign: " + campaign.id()
                );
            }
        }

        @Override
        public Campaign findById(String id) {
            Campaign campaign = campaigns.get(id);

            if (campaign == null) {
                throw new IllegalArgumentException(
                    "Campaign not found: " + id
                );
            }

            return campaign;
        }

        @Override
        public List<Campaign> findAll() {
            return List.copyOf(campaigns.values());
        }
    }

    static class MarketingPolicyService {
        private final MarketingPolicy policy;

        MarketingPolicyService(MarketingPolicy policy) {
            this.policy = policy;
        }

        CampaignEvaluation evaluate(Campaign campaign) {
            List<ReviewReason> reasons = new ArrayList<>();

            if (campaign.status() != CampaignStatus.ACTIVE) {
                reasons.add(ReviewReason.INACTIVE_CAMPAIGN);
            }

            if (campaign.impressions() <
                policy.minimumImpressions()) {
                reasons.add(
                    ReviewReason.INSUFFICIENT_IMPRESSIONS
                );
            }

            if (campaign.roas() < policy.minimumRoas()) {
                reasons.add(ReviewReason.LOW_ROAS);
            }

            if (campaign.conversions() > 0 &&
                campaign.cpa() > policy.maximumCpa()) {
                reasons.add(ReviewReason.HIGH_CPA);
            }

            if (campaign.conversionRate() <
                policy.minimumConversionRate()) {
                reasons.add(ReviewReason.LOW_CONVERSION_RATE);
            }

            Decision decision = reasons.isEmpty()
                ? Decision.ELIGIBLE_FOR_SCALING
                : Decision.REVIEW_OR_OPTIMIZE;

            return new CampaignEvaluation(
                campaign.id(),
                decision,
                reasons
            );
        }

        MarketingPolicy getPolicy() {
            return policy;
        }
    }

    static class ChannelAnalyticsService {
        private final CampaignRepository repository;

        ChannelAnalyticsService(CampaignRepository repository) {
            this.repository = repository;
        }

        List<ChannelMetrics> analyze() {
            Map<Channel, List<Campaign>> groups =
                repository.findAll().stream().collect(
                    Collectors.groupingBy(
                        Campaign::channel,
                        () -> new EnumMap<>(Channel.class),
                        Collectors.toList()
                    )
                );

            return groups.entrySet().stream()
                .map(entry -> {
                    List<Campaign> campaigns = entry.getValue();

                    double spend = campaigns.stream()
                        .mapToDouble(Campaign::spend).sum();

                    double revenue = campaigns.stream()
                        .mapToDouble(Campaign::revenue).sum();

                    long impressions = campaigns.stream()
                        .mapToLong(Campaign::impressions).sum();

                    long clicks = campaigns.stream()
                        .mapToLong(Campaign::clicks).sum();

                    long conversions = campaigns.stream()
                        .mapToLong(Campaign::conversions).sum();

                    return new ChannelMetrics(
                        entry.getKey(),
                        campaigns.size(),
                        spend,
                        revenue,
                        impressions,
                        clicks,
                        conversions
                    );
                })
                .sorted((a, b) ->
                    Double.compare(b.roas(), a.roas())
                )
                .toList();
        }
    }

    static class BudgetAllocationService {
        private final CampaignRepository repository;
        private final MarketingPolicyService policyService;

        BudgetAllocationService(
            CampaignRepository repository,
            MarketingPolicyService policyService
        ) {
            this.repository = repository;
            this.policyService = policyService;
        }

        Map<String, Double> allocate(double availableBudget) {
            if (!Double.isFinite(availableBudget) ||
                availableBudget < 0) {
                throw new IllegalArgumentException(
                    "Invalid available budget"
                );
            }

            List<Campaign> eligible = repository.findAll().stream()
                .filter(c -> c.status() == CampaignStatus.ACTIVE)
                .filter(c -> c.conversions() > 0)
                .filter(c ->
                    c.roas() >= policyService.getPolicy().minimumRoas()
                )
                .toList();

            double totalWeight = eligible.stream()
                .mapToDouble(Campaign::roas)
                .sum();

            if (eligible.isEmpty() ||
                totalWeight <= 0 || availableBudget == 0) {
                return Collections.emptyMap();
            }

            Map<String, Double> allocations = new HashMap<>();

            for (Campaign campaign : eligible) {
                allocations.put(
                    campaign.id(),
                    availableBudget * campaign.roas() / totalWeight
                );
            }

            return Collections.unmodifiableMap(allocations);
        }
    }

    static class ExecutiveReportingService {
        private final CampaignRepository repository;
        private final ChannelAnalyticsService channelService;
        private final MarketingPolicyService policyService;

        ExecutiveReportingService(
            CampaignRepository repository,
            ChannelAnalyticsService channelService,
            MarketingPolicyService policyService
        ) {
            this.repository = repository;
            this.channelService = channelService;
            this.policyService = policyService;
        }

        void printReport() {
            List<Campaign> campaigns = repository.findAll();

            double spend = campaigns.stream()
                .mapToDouble(Campaign::spend).sum();

            double revenue = campaigns.stream()
                .mapToDouble(Campaign::revenue).sum();

            long conversions = campaigns.stream()
                .mapToLong(Campaign::conversions).sum();

            long clicks = campaigns.stream()
                .mapToLong(Campaign::clicks).sum();

            long impressions = campaigns.stream()
                .mapToLong(Campaign::impressions).sum();

            System.out.println("\nMARKETING EXECUTIVE REPORT");
            System.out.println("Generated: " + Instant.now());
            System.out.println("Campaign count: " + campaigns.size());
            System.out.printf("Spend: %.2f%n", spend);
            System.out.printf("Revenue: %.2f%n", revenue);
            System.out.println("Conversions: " + conversions);

            System.out.printf(
                "Aggregate CTR: %.2f%%%n",
                impressions == 0 ? 0 :
                    100.0 * clicks / impressions
            );

            System.out.printf(
                "Aggregate conversion rate: %.2f%%%n",
                clicks == 0 ? 0 :
                    100.0 * conversions / clicks
            );

            System.out.printf(
                "Aggregate ROAS: %.2f%n",
                spend == 0 ? 0 : revenue / spend
            );

            System.out.printf(
                "Aggregate ROI: %.2f%%%n",
                spend == 0 ? 0 :
                    100.0 * (revenue - spend) / spend
            );

            System.out.println("\nCHANNEL PERFORMANCE");

            for (ChannelMetrics metrics : channelService.analyze()) {
                System.out.printf(
                    "%s | Campaigns: %d | Spend: %.2f | " +
                    "Revenue: %.2f | CTR: %.2f%% | " +
                    "Conversion rate: %.2f%% | CPA: %.2f | " +
                    "ROAS: %.2f%n",
                    metrics.channel(),
                    metrics.campaignCount(),
                    metrics.spend(),
                    metrics.revenue(),
                    metrics.ctr() * 100,
                    metrics.conversionRate() * 100,
                    metrics.cpa(),
                    metrics.roas()
                );
            }

            System.out.println("\nCAMPAIGN EVALUATION");

            for (Campaign campaign : campaigns) {
                System.out.println(
                    campaign.id() + " -> " +
                    policyService.evaluate(campaign)
                );
            }
        }
    }

    public static void main(String[] args) {
        try {
            CampaignRepository repository =
                new InMemoryCampaignRepository();

            List<Campaign> sampleData = List.of(
                new Campaign(
                    "C001", "Search Acquisition", Channel.SEARCH,
                    100000, 75000, 500000, 25000, 1500, 300000,
                    CampaignStatus.ACTIVE
                ),
                new Campaign(
                    "C002", "Social Awareness", Channel.SOCIAL,
                    80000, 60000, 800000, 18000, 500, 120000,
                    CampaignStatus.ACTIVE
                ),
                new Campaign(
                    "C003", "Email Retention", Channel.EMAIL,
                    40000, 20000, 200000, 30000, 3000, 180000,
                    CampaignStatus.ACTIVE
                ),
                new Campaign(
                    "C004", "Display Retargeting", Channel.DISPLAY,
                    60000, 45000, 400000, 10000, 900, 135000,
                    CampaignStatus.ACTIVE
                ),
                new Campaign(
                    "C005", "Affiliate Acquisition", Channel.AFFILIATE,
                    50000, 30000, 150000, 12000, 1000, 150000,
                    CampaignStatus.ACTIVE
                )
            );

            sampleData.forEach(repository::save);

            MarketingPolicy policy = new MarketingPolicy(
                2.0,
                500,
                0.02,
                1000,
                1
            );

            MarketingPolicyService policyService =
                new MarketingPolicyService(policy);

            ChannelAnalyticsService channelService =
                new ChannelAnalyticsService(repository);

            BudgetAllocationService budgetService =
                new BudgetAllocationService(
                    repository,
                    policyService
                );

            ExecutiveReportingService reportingService =
                new ExecutiveReportingService(
                    repository,
                    channelService,
                    policyService
                );

            if (Math.abs(
                repository.findById("C001").roas() - 4.0
            ) > 0.000001) {
                throw new IllegalStateException("ROAS test failed");
            }

            reportingService.printReport();

            System.out.println("\nBUDGET ALLOCATION");

            budgetService.allocate(100000).forEach(
                (id, amount) ->
                    System.out.printf("%s: %.2f%n", id, amount)
            );

            System.out.println("\nValidation completed.");

        } catch (Exception exception) {
            System.err.println(
                "Marketing analytics failure: " +
                exception.getMessage()
            );

            System.exit(1);
        }
    }
}
