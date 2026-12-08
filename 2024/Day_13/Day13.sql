declare @Input varchar(max) = 
'Button A: X+94, Y+34
Button B: X+22, Y+67
Prize: X=8400, Y=5400

Button A: X+26, Y+66
Button B: X+67, Y+21
Prize: X=12748, Y=12176

Button A: X+17, Y+86
Button B: X+84, Y+37
Prize: X=7870, Y=6450

Button A: X+69, Y+23
Button B: X+27, Y+71
Prize: X=18641, Y=10279'

drop table if exists #Input
select cast([key] as int) ID
	, cast(json_value([value], '$[0].X') as bigint) Xa
	, cast(json_value([value], '$[0].Y') as bigint) Ya
	, cast(json_value([value], '$[1].X') as bigint) Xb
	, cast(json_value([value], '$[1].Y') as bigint) Yb
	, cast(json_value([value], '$[2].X') as bigint) Xp
	, cast(json_value([value], '$[2].Y') as bigint) Yp
into #Input
from openjson('[' + replace(replace(replace(replace(replace(replace(replace(@Input, char(13)+char(10)+'Button ', 'Button ')
							, char(13)+char(10)+'Prize: X=', '}, {"X":'), 'Button A: X+', '[{"Button": "A", "X":'), ', Y+', ', "Y":')
							, 'Button B: X+', '}, {"Button": "B", "X":'), 'Y=', '"Y":') + '}]', char(13)+char(10), '}],') + ']'

				) r

select sum(3*a + b) Answer1
from #Input
	cross apply (select cast(least(greatest(Xp/least(Xa, Xb), Yp/least(Ya, Yb)), 100) as bigint) mult) m
	cross apply (select top 1 *
					from (select [value] a, [value]*Xa Xa1, [value]*Ya Ya1 
							from generate_series(cast(1 as bigint), mult)
							) am
						inner join
						(select [value] b, [value]*Xb Xb1, [value]*Yb Yb1 
							from generate_series(cast(1 as bigint), mult)
							) bm
							on Xa1 + Xb1 = Xp
							and Ya1 + Yb1 = Yp
					order by a + b
				) m1

--Using Cramer's rule
select floor(sum(A*3 + B)) Answer2
from #Input
	cross apply (select Xa a1
					, Xb b1
					, Ya a2
					, Yb b2
					, Xp + 10000000000000 c1
					, Yp + 10000000000000 c2
				) i
	cross apply (select (c1*b2 - b1*c2)/(a1*b2 - b1*a2) A
					, (a1*c2 - c1*a2)/(a1*b2 - b1*a2) B
				) i1
where round(A, 0) = A
	and round(B, 0) = B