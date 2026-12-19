// Day 116: product funnel and engagement metrics.
#include <iomanip>
#include <iostream>
double rate(double n,double d){return d==0?0:n/d*100;}
int main(){
 const double visitors=10000,signups=2200,activated=1600,retained30=980;
 const double featureUsers=700,dau=750,mau=3000;
 if(!(retained30<=activated&&activated<=signups&&signups<=visitors&&featureUsers<=mau&&dau<=mau))return 1;
 std::cout<<std::fixed<<std::setprecision(2)<<"PRODUCT ANALYTICS | Adoption and engagement\n";
 std::cout<<"Visitor to signup: "<<rate(signups,visitors)<<"%\n"
 <<"Signup to activation: "<<rate(activated,signups)<<"%\n"
 <<"Activation to 30-day retention: "<<rate(retained30,activated)<<"%\n"
 <<"Visitor to retained user: "<<rate(retained30,visitors)<<"%\n"
 <<"Feature adoption among MAU: "<<rate(featureUsers,mau)<<"%\n"
 <<"DAU/MAU stickiness: "<<rate(dau,mau)<<"%\n";
}
