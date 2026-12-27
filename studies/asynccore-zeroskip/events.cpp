// Discrete event simulator. Wires and gates are separate events. All values are
// transitions away from the spacer polarity checked by the structural audit.
#include <algorithm>
#include <array>
#include <iostream>
#include <queue>
#include <random>
#include <stdexcept>
#include <vector>
using namespace std;
struct Edge { int dst, id; bool local; };
struct Node {
    vector<Edge> fan;
    int arity=0, pins=0, req=-1;
    bool join=false, pending=false, value=false;
    vector<int> groups;
};
struct Event {
    int time, dst, pin; // pin -1 means gate or input, -2 means request response
    bool operator<(const Event &b) const { return time>b.time; }
};
int main() {
    int size,n,ng,enc,control;
    if (!(cin>>size>>n>>ng>>enc>>control)) return 2;
    vector<Node> v(size);
    int wires=0;
    for(int i=0;i<n;i++){
        int y,c,k; cin>>y>>c>>k;
        v[y].join=c; v[y].arity=k;
        while(k--){
            int b,local; cin>>b>>local;
            v[b].fan.push_back({y,wires++,bool(local)});
        }
    }
    vector<int> ones(ng);
    for(int i=0;i<ng;i++){
        int k,b; cin>>k;
        while(k--){ cin>>b; v[b].groups.push_back(i); }
    }
    auto port=[](int k){vector<int> p(k); for(int &i:p)cin>>i;return p;};
    auto a=port(16), b=port(16), op=port(3), acc=port(enc?0:32),
         out=port(32), req=port(enc?0:4);
    int done; cin>>done;
    for(int i=0;i<int(req.size());i++)v[req[i]].req=i;
    mt19937 rng(50051);
    int A,B,C,tag,slow,scale,kind;
    long long duration[3]={}, count[3]={}, trials[5]={}, unit[3]={};
    int maximum[3]={}, early[2]={}, first[2]={-1,-1};
    while(cin>>A>>B>>C>>tag>>slow>>scale>>kind){
        ++trials[kind];
        int product=A*B, result=(C+product)&65535, elapsed=0;
        auto digit=[](int x,int i){return (x>>(2*i))&3;};
        auto need=[&](int i){
            return tag==2 || (tag==1 && (i<4 || ((C&((1<<(2*i))-1))+product >= (1<<(2*i)))));
        };
        for(int data=1;data>=0;--data){
            priority_queue<Event> q;
            auto wire=[&](int id){
                if(slow>=0)return id==slow?scale:1;
                return 1+int(rng()%scale);
            };
            auto gate=[&](){return slow!=-1?1:1+int(rng()%7);};
            auto input=[&](int x){q.push({wire(-1),x,-1});};
            if(!enc)input(op[tag]);
            for(int i=0;i<(enc||tag==2?4:tag==1?2:0);i++){
                input(a[4*i+digit(A,i)]);
                input(b[4*i+digit(B,i)]);
            }
            if(!enc)for(int i=0;i<(tag==2?8:tag==1?4:0);i++)
                input(acc[4*i+digit(C,i)]);
            int ack=-1, late=-1;
            auto receive=[&](int t,int dst){
                auto &g=v[dst];
                g.pins+=data?1:-1;
                if(g.pins<0||g.pins>g.arity)throw runtime_error("bad wire");
                bool want=g.join?(g.pins==g.arity || (g.value&&g.pins)):g.pins!=0;
                if(g.pending && want==g.value)throw runtime_error("withdrawn event");
                if(!g.pending && want!=g.value){
                    g.pending=true;
                    q.push({t+gate(),dst,-1});
                }
            };
            while(!q.empty()){
                auto [t,x,pin]=q.top();q.pop();
                if(t>ack && ack>=0 && late<0)late=t;
                if(pin>=0){receive(t,x);continue;}
                if(pin==-2){
                    q.push({t+wire(-1),acc[4*x+digit(C,x)],-1});
                    continue;
                }
                auto &g=v[x];
                if(g.value==data)throw runtime_error("nonmonotone");
                g.value=data;g.pending=false;
                if(!enc && !tag && x!=op[0] && x!=done)throw runtime_error("skip leak");
                for(int j:g.groups){
                    ones[j]+=data?1:-1;
                    if(ones[j]>1||ones[j]<0)throw runtime_error("rail exclusion");
                }
                if(x==done)ack=t;
                if(g.req>=0){
                    if(tag!=1||!need(g.req+4))throw runtime_error("spurious request");
                    q.push({t+wire(-1),g.req+4,-2});
                }
                for(auto e:g.fan){
                    if(e.local)receive(t,e.dst);
                    else q.push({t+wire(e.id),e.dst,e.id});
                }
            }
            if(ack<0)throw runtime_error("deadlock");
            if(late>=0){
                if(!control)throw runtime_error("early acknowledgement");
                ++early[data];
                if(first[data]<0)first[data]=slow;
            }
            elapsed+=ack;
            for(int i=0;i<32;i++){
                int j=i/4;
                bool wanted=enc?((tag==2||(tag==1&&j%4<2))&&digit(j<4?A:B,j%4)==i%4):
                                   need(j)&&digit(result,j)==i%4;
                if(v[out[i]].value!=(data&&wanted))throw runtime_error("output");
            }
            if(enc)for(int i=0;i<3;i++){
                if(v[op[i]].value!=(data&&i==tag))throw runtime_error("operation");
            }
            if(!data)for(auto &g:v)if(g.pins||g.pending||g.value)throw runtime_error("dirty reset");
        }
        if(kind==4)unit[tag]+=elapsed;
        if(!kind){
            duration[tag]+=elapsed; count[tag]++;maximum[tag]=max(maximum[tag],elapsed);
        }
    }
    for(int i=0;i<4;i++)cout<<trials[i]<<" ";
    for(int i=0;i<3;i++)cout<<count[i]<<" "<<duration[i]<<" "<<maximum[i]<<" ";
    for(int i=0;i<2;i++)cout<<early[i]<<" "<<first[i]<<" ";
    for(auto t:unit)cout<<t<<" ";
    cout<<"\n";
}
