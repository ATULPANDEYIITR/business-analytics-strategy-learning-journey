#!/usr/bin/env python3
"""Day 116: Product adoption funnel, retention, feature adoption, and stickiness."""
def rate(numerator,denominator):
    return 0.0 if denominator==0 else numerator/denominator*100
def main():
    visitors,signups,activated,retained30=10000,2200,1600,980
    feature_users,dau,mau=700,750,3000
    if not (0<=retained30<=activated<=signups<=visitors) or not (0<=feature_users<=mau) or not (0<=dau<=mau):
        raise ValueError("Funnel and active-user counts must be logically consistent.")
    print("PRODUCT ANALYTICS | Adoption and engagement")
    print(f"Visitor to signup: {rate(signups,visitors):.2f}%")
    print(f"Signup to activation: {rate(activated,signups):.2f}%")
    print(f"Activation to 30-day retention: {rate(retained30,activated):.2f}%")
    print(f"Visitor to retained user: {rate(retained30,visitors):.2f}%")
    print(f"Feature adoption among MAU: {rate(feature_users,mau):.2f}%")
    print(f"DAU/MAU stickiness: {rate(dau,mau):.2f}%")
if __name__=="__main__":main()
